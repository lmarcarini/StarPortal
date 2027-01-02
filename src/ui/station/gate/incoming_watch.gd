class_name IncomingWatch
extends Node
## Plays an incoming call in the portal view (owner, 2026-12-30). When a wormhole dials in it asks
## for the Gate and opens the view, which holds the clock. The eight seals lock one by one; until
## the last the player may move the Shutter. A Shutter fully closed by then shuts the caller out;
## one still closing is thrown open. Then the call is settled (ResolveIncomingCommand) and the
## view stays while a team walks out, its report is read or its call is answered. The first view
## bound to the running simulation stages its calls (SimClock.stage_calls).
## Bible: docs/content/interface-rethink.md section 4 (Gate, Incoming calls)

## A call is about to play: the Gate should be shown.
signal gate_wanted

## NONE: no call. LOCKING: the seals lock. OPENING: the horizon bursts out. AFTER: what came of it
## is seen. REPORT: the team report, or a talk, has the screen.
enum Stage { NONE, LOCKING, OPENING, AFTER, REPORT }

## Seconds a seal takes: with a Shutter to close, with none, and once the call is known as ours.
const SEAL_SECONDS: float = 1.5
## Seconds a seal takes at a base with a Shutter and Seal damping (S26).
const DAMPED_SECONDS: float = 2.5
const WATCHED_SECONDS: float = 0.75
const OURS_SECONDS: float = 0.45
## Seconds from the last seal until the horizon stands, and the view stays after.
const OPENING_SECONDS: float = 1.9
const AFTER_SECONDS: float = 2.6
## Longest the view waits for people on the ramp, in seconds.
const LONGEST: float = RampSendOff.MAX_SECONDS + 4.0

var _portal: PortalView = null
var _panel: AlienPanel = null
var _report: TeamReportScreen = null
var _simulation: Simulation = null
var _ring: RingLayer = null
var _walking: Callable = Callable()
var _stage: Stage = Stage.NONE
var _seals: float = 0.0
var _time: float = 0.0


func _enter_tree() -> void:
	EventBus.incoming_wormhole.connect(_on_incoming)


func _exit_tree() -> void:
	EventBus.incoming_wormhole.disconnect(_on_incoming)
	_reset()
	if SimClock.simulation != null and SimClock.simulation == _simulation:
		SimClock.stage_calls(false)


## Plays calls in [param portal], closing [param panel] (it would cover them); [param report] waits
## until the team is down the ramp.
func install(portal: PortalView, panel: AlienPanel, report: TeamReportScreen) -> void:
	name = "IncomingWatch"
	_portal = portal
	_panel = panel
	_report = report
	report.held_back = is_playing


## Follows [param simulation]'s calls on [param ring]; [param walking] is true while people walk
## the ramp. A call that waits in a loaded game plays from its first seal.
func setup(simulation: Simulation, ring: RingLayer, walking: Callable) -> void:
	_reset()
	_simulation = simulation
	_ring = ring
	_walking = walking
	_portal.get_desk_layer().shutter_moving = _is_shutter_moving
	if SimClock.simulation != simulation:
		return
	SimClock.stage_calls(true)
	if simulation.state.gate.has_incoming():
		_begin.call_deferred()


## Where the call is.
func get_stage() -> Stage:
	return _stage


## True from the first seal until what came of the call has been seen (the report waits).
func is_playing() -> bool:
	return _stage in [Stage.LOCKING, Stage.OPENING, Stage.AFTER]


## Moves the call on by [param delta] seconds.
func advance(delta: float) -> void:
	if _stage == Stage.NONE:
		return
	if not _portal.visible:
		_settle_unseen()
		return
	_time += delta
	if _stage in [Stage.LOCKING, Stage.OPENING] and not _simulation.state.gate.has_incoming():
		# Answered or settled some other way.
		RingLook.call_seals = RingLook.NO_CALL
		_go(Stage.AFTER)
	match _stage:
		Stage.LOCKING:
			_seals += delta / _seal_seconds()
			RingLook.call_seals = mini(floori(_seals), RingLook.SEALS)
			if _seals >= RingLook.SEALS:
				_lock()
		Stage.OPENING:
			if _time >= OPENING_SECONDS:
				_settle()
		Stage.AFTER:
			var walking: bool = _walking.is_valid() and _walking.call() == true
			if _time >= AFTER_SECONDS and (not walking or _time >= LONGEST):
				_go(Stage.REPORT)
		Stage.REPORT:
			if _time > 0.1 and not _is_talking():
				_end()


func _process(delta: float) -> void:
	advance(delta)


func _on_incoming(_caller: StringName) -> void:
	_begin()


func _begin() -> void:
	if _stage != Stage.NONE or _portal == null or _simulation == null:
		return
	if SimClock.simulation != _simulation or not _simulation.state.gate.has_incoming():
		return
	gate_wanted.emit()
	if not _portal.get_parent_control().is_visible_in_tree():
		_submit(ResolveIncomingCommand.new())
		return
	if _panel.visible:
		_panel.close()
	_seals = 0.0
	RingLook.call_seals = 0
	_go(Stage.LOCKING)
	_portal.calling = true
	_portal.open()


func _seal_seconds() -> float:
	var state: GameState = _simulation.state
	if CallerTrace.knows_team(state, floori(_seals)):
		return OURS_SECONDS
	if not ShutterRules.is_installed(state):
		return WATCHED_SECONDS
	return DAMPED_SECONDS if ResearchPerks.has(state, ResearchPerks.SEAL_DAMPING) else SEAL_SECONDS


## The eighth seal locks: a Shutter not shut all the way is thrown open and the horizon bursts out.
func _lock() -> void:
	if ShutterRules.is_closed(_simulation.state) and _ring.shutter_amount >= 1.0:
		_settle()
		return
	if ShutterRules.is_closed(_simulation.state):
		_submit(SetShutterCommand.create(false))
	RingLook.call_seals = RingLook.CALL_OPEN
	_go(Stage.OPENING)


func _settle() -> void:
	var opened: bool = not ShutterRules.is_closed(_simulation.state)
	RingLook.call_seals = RingLook.NO_CALL
	_go(Stage.AFTER)
	_submit(ResolveIncomingCommand.new())
	if not opened:
		_portal.call_line = "PORTAL_SHUT_OUT"
	elif IncomingCalls.is_jammed(_simulation.state):
		_portal.call_line = "PORTAL_HOSTILES"


## The view was left in the middle of the call: it is settled as the Shutter stands.
func _settle_unseen() -> void:
	var waits: bool = _simulation.state.gate.has_incoming()
	_reset()
	if waits:
		_submit(ResolveIncomingCommand.new())


func _is_shutter_moving() -> bool:
	return _ring != null and _ring.shutter_amount > 0.0 and _ring.shutter_amount < 1.0


func _is_talking() -> bool:
	return _report.visible or _simulation.state.conversations.active != null


func _end() -> void:
	_reset()
	_portal.leave()


func _reset() -> void:
	_stage = Stage.NONE
	RingLook.call_seals = RingLook.NO_CALL
	if _portal != null:
		_portal.calling = false
		_portal.call_line = ""


func _go(stage: Stage) -> void:
	_stage = stage
	_time = 0.0


func _submit(command: Command) -> void:
	_simulation.submit(command)
