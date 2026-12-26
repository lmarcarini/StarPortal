class_name StationKeys
extends Control
## The frame's four station keys, bottom left (interface-reference.md section 4,
## station_keys): Gate, Base, Lab and Office, 148 x 168 and 10 px apart, each a 56 px icon
## over a 26 px label. The current station's key is amber. The Lab key is off (dim, unavailable)
## until a Research Lab exists. The keys carry no news: the wire does (owner, 2026-12-24). In a
## blackout they lose their backlight and the Base key, where the fix is, gets a red lamp and
## outline. Keyboard (F1-F4, Q/E), mouse and gamepad.
## Bible: docs/content/interface-reference.md section 4

## The player pressed the key of [param station].
signal station_chosen(station: StringName)

## Key size and gap, in pixels.
const KEY: Vector2 = Vector2(148, 168)
const GAP: float = 10.0
## How the keys look with no backlight.
const UNLIT: Color = Color(0.62, 0.62, 0.6)

var _switcher: ViewSwitcher = null
var _keys: Dictionary[StringName, StationClamp] = {}
var _blackout: bool = false


func _init() -> void:
	name = &"StationKeys"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x: float = 0.0
	for station: StringName in ViewSwitcher.STATION_ORDER:
		var key: StationClamp = StationClamp.new()
		key.place = _keys.size()
		key.name = String(station).capitalize() + "Station"
		key.icon_id = station
		key.label = "STATION_" + String(station).to_upper()
		key.label_size = 26
		key.position = Vector2(x, 0)
		key.size = KEY
		key.pressed.connect(station_chosen.emit.bind(station))
		add_child(key)
		_keys[station] = key
		x += KEY.x + GAP
	size = Vector2(x - GAP, KEY.y)


func _ready() -> void:
	for station: StringName in _keys:
		_keys[station].set_help("STATION_KEY_" + String(station).to_upper())


## Makes the keys the Ring's clamps, with the Ring's centre at this control's origin
## ([param on]), or the bottom bar's row.
func set_on_ring(on: bool) -> void:
	for station: StringName in _keys:
		var key: StationClamp = _keys[station]
		key.on_ring = on
		var box: Rect2 = Rect2(Vector2(key.place * (KEY.x + GAP), 0), KEY)
		if on:
			box = RingLayout.clamp_box(key.place)
		key.position = box.position
		key.size = box.size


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
