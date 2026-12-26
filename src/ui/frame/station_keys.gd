class_name StationKeys
extends Control
## The four station keys (interface-reference.md section 4, ring_hub): Gate, Base, Lab and
## Office, a disc each on the Ring, whose centre is this control's origin. The current station's
## key is amber. The Lab key is off (dim, unavailable) until a Research Lab exists. The keys carry
## no news: the wire does (owner, 2026-12-24). In a blackout they lose their backlight and the
## Base key, where the fix is, glows red. Keyboard (F1-F4, Q/E), mouse and gamepad.
## Bible: docs/content/interface-reference.md section 4

## The player pressed the key of [param station].
signal station_chosen(station: StringName)

## How the keys look with no backlight.
const UNLIT: Color = Color(0.62, 0.62, 0.6)

var _switcher: ViewSwitcher = null
var _keys: Dictionary[StringName, StationClamp] = {}
var _blackout: bool = false


func _init() -> void:
	name = &"StationKeys"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for station: StringName in ViewSwitcher.STATION_ORDER:
		var key: StationClamp = StationClamp.new()
		key.place = _keys.size()
		key.name = String(station).capitalize() + "Station"
		key.icon_id = station
		key.label = "STATION_" + String(station).to_upper()
		var box: Rect2 = RingLayout.clamp_box(key.place)
		key.position = box.position
		key.size = box.size
		key.pressed.connect(station_chosen.emit.bind(station))
		add_child(key)
		_keys[station] = key


## Follows [param switcher]'s stations.
func bind(switcher: ViewSwitcher) -> void:
	_switcher = switcher
	if not switcher.stations_changed.is_connected(refresh):
		switcher.stations_changed.connect(refresh)
	refresh()


## Lights the current station's key; an unavailable station's key is off.
func refresh() -> void:
	if _switcher == null:
		return
	for station: StringName in _keys:
		var key: RefKey = _keys[station]
		key.disabled = not _switcher.is_station_available(station)
		var current: bool = station == _switcher.current_station()
		key.style = RefPaint.KeyStyle.AMBER if current else RefPaint.KeyStyle.STEEL
		var flagged: bool = _blackout and station == &"base"
		key.lamp = flagged
		key.alarm = flagged
		key.modulate = UNLIT if _blackout and not flagged else Color.WHITE


## Shows the blackout look while [param on].
func set_blackout(on: bool) -> void:
	if on == _blackout:
		return
	_blackout = on
	refresh()


## Whether the keys show the blackout look.
func is_blackout() -> bool:
	return _blackout


## The key of [param station].
func get_key(station: StringName) -> RefKey:
	return _keys[station]


## Whether [param station]'s key is the current one (amber).
func is_current(station: StringName) -> bool:
	return _keys[station].style == RefPaint.KeyStyle.AMBER


## Whether [param station]'s blackout lamp is lit.
func has_lamp(station: StringName) -> bool:
	return _keys[station].lamp


## The keys that can be pressed, in order.
func get_buttons() -> Array[Button]:
	var found: Array[Button] = []
	for station: StringName in ViewSwitcher.STATION_ORDER:
		if not _keys[station].disabled:
			found.append(_keys[station])
	return found
