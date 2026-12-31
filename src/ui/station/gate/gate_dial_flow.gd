class_name GateDialFlow
extends Node
## How a dial plays at the Gate station and leads into the portal view. A dial accepted from the
## console (a destination card's DIAL) or from the alien panel's sphere opens the panel on the
## address and plays its lock sequence, with the clock held ([constant HOLD]) so the dial is
## the sequence: once the seven seals are set the Ring is run until it resolves, then the panel
## gives way to the portal view: flooded with light for a lock, or for the Ring to show why the
## dial failed (DialFailureShow), after which a dial composed on the panel goes back to it. An
## address the Ring has not the power for plays the same way, but no dial is submitted. While
## a wormhole is open the Ring (PortalHotspot) opens the view again. Also keeps the station's
## own send rail quiet: the send keys are only in the portal view.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Composing; The portal view)

## The clock hold while the lock sequence plays.
const HOLD: StringName = &"dial_sequence"

## The hotspot on the open Ring.
var hotspot: PortalHotspot = PortalHotspot.new()
## Opens the portal view for a team sent from elsewhere.
var watch: SendOffWatch = SendOffWatch.new()
## Plays incoming calls in the portal view.
var calls: IncomingWatch = IncomingWatch.new()
## Plays failed dials in the portal view.
var failures: DialFailureShow = DialFailureShow.new()

var _portal: PortalView = null
var _simulation: Simulation = null
var _console: GateConsole = null
var _panel: AlienPanel = null
var _holding: bool = false
## Why the dial being played cannot work (the Ring lacks the power), or fell through.
var _reason: HorizonFailure.Kind = HorizonFailure.Kind.NONE


## Adds itself and [param portal] to [param view] (the portal just over its Station) and wires
## [param console] and [param panel] to them. The hotspot is added to the Station as a layer by
## the view once the Ring's layers are in.
func install(view: Control, portal: PortalView, console: GateConsole, panel: AlienPanel) -> void:
	_portal = portal
	_console = console
	_panel = panel
	name = "DialFlow"
	view.add_child(self)
	view.add_child(CoverShield.new())
	watch.install(portal, panel)
	view.add_child(watch)
	calls.gate_wanted.connect(watch.gate_wanted.emit)
	view.add_child(calls)
	failures.install(portal)
	failures.finished.connect(_on_failure_shown)
	view.add_child(failures)
	_portal.name = "PortalView"
	_portal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.add_child(portal)
	view.move_child(portal, view.get_node(^"%Station").get_index() + 1)
	_console.dialled.connect(_on_dialled)
	_console.underpowered.connect(_on_underpowered)
	_panel.dial_requested.connect(_on_panel_dial)
	_panel.closed.connect(_on_panel_closed)
	_panel.seals_set.connect(resolve)
	_panel.travelled.connect(_on_travelled)
	_panel.dial_failed.connect(_on_dial_failed)
	hotspot.portal_pressed.connect(_portal.open)
	_portal.visibility_changed.connect(_on_portal_shown)
	_portal.closed.connect(_on_portal_closed)


## Keeps the station's own send [param rail] quiet: never drawn and deaf to the keys 1 to 5
## (owner 2026-12-20: with a wormhole open the keys are in the portal view, reached by clicking
## the open Ring). Code can still press its keys.
func quiet(rail: SendRail) -> void:
	rail.headless = true
	rail.takes_keys = false
	rail.refresh()


## Reads [param simulation] over [param station]; [param busy] is true while people walk the
## ramp. A clock hold of the sequence kept in a save is let go.
func setup(simulation: Simulation, station: StationScene, busy: Callable) -> void:
	_release()
	_reason = HorizonFailure.Kind.NONE
	_simulation = simulation
	hotspot.bind(simulation, station)
	watch.setup(station, busy)
	_portal.setup(simulation, station, watch.is_busy)
	if simulation.state.clock.holds.has(HOLD):
		TimeControl.release_hold(simulation.state.clock, HOLD)


## Runs the Ring until the dial resolves (the seven seals are set), then ends the lock sequence:
## it opens when a wormhole is open, else it falls through. A dial the Ring lacks the power for
## takes no time: it never started.
func resolve() -> void:
	if _simulation == null:
		return
	if _reason != HorizonFailure.Kind.NONE:
		_panel.end_dial(false)
		return
	var gate: GateState = _simulation.state.gate
	var limit: int = _simulation.state.balance.dial_duration_ticks + 2
	var ran: int = 0
	while ran < limit and (gate.mode == GateState.RingMode.DIALING or ran == 0):
		if SimClock.simulation == _simulation:
			SimClock.step_ticks(1)
		else:
			_simulation.advance_tick()
		ran += 1
	var opened: bool = gate.mode == GateState.RingMode.LOCKED
	if not opened and not gate.dial_log.is_empty():
		_reason = HorizonFailure.of_outcome(gate.dial_log[-1].outcome)
	_panel.end_dial(opened)


func _on_dialled(address: GateAddress) -> void:
	_play(address, HorizonFailure.Kind.NONE)


func _on_underpowered(address: GateAddress, reason: HorizonFailure.Kind) -> void:
	_play(address, reason)


func _play(address: GateAddress, reason: HorizonFailure.Kind) -> void:
	if _panel.is_locking() or failures.is_playing():
		return
	_reason = reason
	if not _holding and _simulation != null:
		_holding = true
		if SimClock.simulation == _simulation:
			SimClock.hold(HOLD)
		else:
			TimeControl.add_hold(_simulation.state.clock, HOLD)
	_panel.play_dial(address)


func _on_panel_dial(address: GateAddress) -> void:
	_console.select_composing(address)
	_console.press_main_key()
	if not _panel.is_locking():
		_panel.show_refusal(_console.get_key_reason())


## DIAL dials the address as it was left on the panel, not as it was last dialled.
func _on_panel_closed() -> void:
	_console.update_composing(_panel.get_address())


func _on_travelled() -> void:
	_portal.open()
	_release()


## The Ring shows why; the view holds the clock before the sequence lets it go.
func _on_dial_failed() -> void:
	var reason: HorizonFailure.Kind = _reason
	_reason = HorizonFailure.Kind.NONE
	failures.play(reason)
	_release()


## Back to the address composed on the panel, with the reason on its centre key.
func _on_failure_shown(reason: HorizonFailure.Kind) -> void:
	if _panel.is_from_card() or not _console.is_visible_in_tree():
		return
	_panel.open()
	_panel.show_refusal(HorizonFailure.REASONS[reason])


func _release() -> void:
	if not _holding or _simulation == null:
		return
	_holding = false
	if SimClock.simulation == _simulation:
		SimClock.release(HOLD)
	else:
		TimeControl.release_hold(_simulation.state.clock, HOLD)


func _on_portal_closed() -> void:
	if _console.is_visible_in_tree():
		_console.get_main_key().grab_focus()


func _on_portal_shown() -> void:
	hotspot.active = not _portal.visible


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and hotspot.get_parent() == null:
		hotspot.free()
