class_name AmbienceAudioDriver
extends AudioDriver
## Driver of the ambience beds (docs/content/m17-sound.md section 4). One bed plays per view:
## Gate station: hall; Base: base, plus a low layer that grows with the deepest dug level;
## Lab, Office, Archive, Personnel, Research, Command: office; main menu: silence.
## Each bed is its own loop key, so a view change fades the old bed out over [constant
## CROSSFADE_S] while the new one fades in (the loop service's own fade in, 0.4 s). Nothing here
## writes to the simulation.

## Seconds the old bed takes to fade out on a view change.
const CROSSFADE_S: float = 1.5
## The low layer, started in the Base view from this many dug levels.
const DEEP_FROM_LEVEL: int = 2
## Dug levels per full volume of the low layer, counted from [constant DEEP_FROM_LEVEL] - 1.
const DEEP_LEVELS_TO_FULL: float = 4.0

const _GATE_VIEWS: Array[StringName] = [&"gate_room"]
const _DEEP_KEY: StringName = &"amb_deep"

var _view: StringName = &""
var _bed: StringName = &""
var _dug: int = 0


## The bed id that should play now ([code]&""[/code] for silence), for tests.
func current_bed() -> StringName:
	return _bed


## True while the low layer is running.
func is_deep_layer_on() -> bool:
	return service != null and service.is_loop_running(_DEEP_KEY)


## Depth of the base: how many levels are fully dug (0 when no game is bound).
func dug_levels() -> int:
	return _dug


## The bed of [param view_id]: &"" for no view, gate hall, base, or office for the rest.
static func bed_for_view(view_id: StringName) -> StringName:
	if view_id == &"":
		return &""
	if _GATE_VIEWS.has(view_id):
		return &"amb_gate_hall"
	if view_id == &"base":
		return &"amb_base"
	return &"amb_office"


## Volume 0..1 of the low layer for [param dug] dug levels: 0 above [constant DEEP_FROM_LEVEL].
static func deep_volume(dug: int) -> float:
	if dug < DEEP_FROM_LEVEL:
		return 0.0
	return clampf(float(dug - DEEP_FROM_LEVEL + 1) / DEEP_LEVELS_TO_FULL, 0.0, 1.0)


func on_view(view_id: StringName) -> void:
	_view = view_id
	_refresh()


func _on_bind() -> void:
	_dug = _count_dug()
	_refresh()


func _on_unbind() -> void:
	_bed = &""
	_dug = 0


func _update(_delta: float) -> void:
	var dug: int = _count_dug()
	if dug == _dug:
		return
	_dug = dug
	_refresh_deep()


func _refresh() -> void:
	var wanted: StringName = bed_for_view(_view) if is_bound() else &""
	if wanted != _bed:
		if _bed != &"":
			service.stop_loop(_bed, CROSSFADE_S)
		_bed = wanted
		if _bed != &"":
			service.start_loop(_bed, _bed)
	_refresh_deep()


func _refresh_deep() -> void:
	var volume: float = deep_volume(_dug)
	if _bed != &"amb_base" or volume <= 0.0:
		if is_deep_layer_on():
			service.stop_loop(_DEEP_KEY, CROSSFADE_S)
		return
	service.start_loop(&"amb_base_deep", _DEEP_KEY)
	service.set_loop_volume(_DEEP_KEY, volume)


func _count_dug() -> int:
	var game: GameState = state()
	if game == null:
		return 0
	var count: int = 0
	for level: LevelState in game.base.levels:
		if level.is_dug():
			count += 1
	return count
