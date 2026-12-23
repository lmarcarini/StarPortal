class_name SendOffWatch
extends Node
## Shows the send-off of a team that was not sent from the portal view (owner 2026-12-21): a
## mission order run by the base goes through while the clock runs, and the wormhole would close
## on people still walking the ramp. When a team is sent and the view is not up, it asks for the
## Gate and opens the portal view, which holds the clock; the view's keys wait, and once the last
## of the team is through (and their ripple has run) it closes the view again, so the order goes on
## to close the wormhole.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal view)

## A send-off is about to play: the Gate should be shown.
signal gate_wanted

## Seconds the view stays after the last of the team is through.
const LINGER: float = HorizonRipples.SECONDS
## Longest the view stays for the walk, in seconds.
const LONGEST: float = RampSendOff.MAX_SECONDS + 2.0

var _portal: PortalView = null
var _panel: AlienPanel = null
var _station: StationScene = null
var _floor_busy: Callable = Callable()
var _watching: bool = false
var _walked: float = 0.0
var _linger: float = 0.0


func _enter_tree() -> void:
	EventBus.team_sent.connect(_on_team_sent)


func _exit_tree() -> void:
	EventBus.team_sent.disconnect(_on_team_sent)


## Opens [param portal] for send-offs, closing [param panel] (it would cover them).
func install(portal: PortalView, panel: AlienPanel) -> void:
	name = "SendOffWatch"
	_portal = portal
	_panel = panel


## Watches the people of [param station]; [param floor_busy] is true while a floor cue plays.
func setup(station: StationScene, floor_busy: Callable) -> void:
	_watching = false
	_station = station
	_floor_busy = floor_busy


## True while a send-off it opened the view for plays.
func is_watching() -> bool:
	return _watching


## True while the portal view's keys wait: a send-off is watched, or people walk the floor.
func is_busy() -> bool:
	return _watching or _is_floor_busy()


## Moves the watch on by [param delta] seconds; closes the view once the team is through.
func advance(delta: float) -> void:
	if not _watching:
		return
	if not _portal.visible:
		_watching = false
		return
	_walked += delta
	if is_walking() and _walked < LONGEST:
		return
	_linger -= delta
	if _linger > 0.0:
		return
	_watching = false
	_portal.leave()


func _process(delta: float) -> void:
	advance(delta)


func _on_team_sent(_world: StringName, _purpose: int, _team: Array) -> void:
	if _portal == null or _portal.visible or not _portal.can_open():
		return
	gate_wanted.emit()
	if not _portal.get_parent_control().is_visible_in_tree():
		return
	if _panel.visible:
		_panel.close()
	_watching = true
	_walked = 0.0
	_linger = LINGER
	_portal.open()


func _is_floor_busy() -> bool:
	return _floor_busy.is_valid() and _floor_busy.call() == true


## True while a team walks the ramp. In the 3D hall the team's own sprites say when they are
## through; on the plate the floor cue.
func is_walking() -> bool:
	var view: Station3D = _station.get_3d() if _station != null else null
	var ramp: TeamOnRamp = view.get_root().get_node_or_null(^"TeamOnRamp") if view != null else null
	return not ramp.walkers().is_empty() if ramp != null else _is_floor_busy()
