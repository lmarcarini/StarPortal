class_name SpeedPlate
extends Control
## The top bar's speed plate (interface-reference.md section 4, top_speed): five 40 px keys,
## pause, one key per speed (1×, 3×, 10×, each labelled with its speed) and settings. The key
## of the current speed is amber, so the player always sees how fast time runs. A speed key
## runs the clock at its speed, resuming a paused clock.
## Bible: docs/content/interface-reference.md section 4, game-design.md#time-real-time-with-pause

## The settings key was pressed.
signal settings_requested

## Key side and gap, in pixels.
const KEY: float = 40.0
const GAP: float = 4.0
## SimClock.SPEEDS indices that get a key, slowest first.
const SPEED_INDICES: Array[int] = [1, 2, 3]
## Hover help of each speed key, in SPEED_INDICES order.
const _SPEED_HELP: Array[String] = ["FRAME_PLAY", "FRAME_FAST_3", "FRAME_FAST_10"]

## Key size on the Ring overlay's capsule.
const RING_KEY: Vector2 = Vector2(52, 40)

var pause_key: RefKey = RefKey.new()
## One key per entry of SPEED_INDICES, in the same order.
var speed_keys: Array[RefKey] = []
var settings_key: RefKey = RefKey.new()

var _on_ring: bool = false


func _init() -> void:
	name = &"SpeedPlate"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_key.icon_id = &"pause"
	pause_key.name = &"PauseKey"
	pause_key.pressed.connect(SimClock.pause)
	var keys: Array[RefKey] = [pause_key]
	for index: int in SPEED_INDICES:
		var key := RefKey.new()
		key.label = speed_label(index)
		key.label_size = 20
		key.name = "Speed%dKey" % index
		key.pressed.connect(select_speed.bind(index))
		speed_keys.append(key)
		keys.append(key)
	settings_key.icon_id = &"gear"
	settings_key.name = &"GearKey"
	settings_key.pressed.connect(settings_requested.emit)
	keys.append(settings_key)
	for key: RefKey in keys:
		add_child(key)
	_place_keys()


func _ready() -> void:
	pause_key.set_help("FRAME_PAUSE")
	for i: int in speed_keys.size():
		speed_keys[i].set_help(_SPEED_HELP[i])
	settings_key.set_help("FRAME_SETTINGS")


## Shows the keys on a bronze capsule with the settings on a disc beside it ([param on]), or on
## the top bar's plate.
func set_on_ring(on: bool) -> void:
	_on_ring = on
	_place_keys()
	queue_redraw()


## The label of the key for SimClock.SPEEDS[[param index]]: "1×", "3×", "10×".
static func speed_label(index: int) -> String:
	var speed: float = SimClock.SPEEDS[index]
	if is_equal_approx(speed, roundf(speed)):
		return "%d×" % roundi(speed)
	return "%s×" % String.num(speed, 1)


## Runs the clock at SimClock.SPEEDS[[param index]]: resumes a paused clock (while a hold
## lasts, the clock runs when it ends).
func select_speed(index: int) -> void:
	if SimClock.simulation == null:
		return
	SimClock.set_speed_index(index)
	SimClock.resume()
	refresh()


## Lights the key of the current speed: pause while paused (or held), else the speed key of
## the player's speed (the 1× key for anything slower).
func refresh() -> void:
	if SimClock.simulation == null:
		return
	var current: RefKey = key_for(SimClock.simulation.state.clock)
	for key: RefKey in [pause_key] + speed_keys:
		key.style = RefPaint.KeyStyle.AMBER if key == current else RefPaint.KeyStyle.STEEL


## The key lit for [param clock].
func key_for(clock: ClockState) -> RefKey:
	if clock.is_paused:
		return pause_key
	for i: int in range(SPEED_INDICES.size() - 1, -1, -1):
		if clock.speed_index >= SPEED_INDICES[i]:
			return speed_keys[i]
	return speed_keys[0]


## The keys in focus order.
func get_buttons() -> Array[Button]:
	var buttons: Array[Button] = [pause_key]
	buttons.append_array(speed_keys)
	buttons.append(settings_key)
	return buttons


func _place_keys() -> void:
	var keys: Array[RefKey] = [pause_key]
	keys.append_array(speed_keys)
	var pitch: float = RING_KEY.x if _on_ring else KEY + GAP
	for i: int in keys.size():
		keys[i].skin = RefKey.Finish.BARE if _on_ring else RefKey.Finish.PLATE
		keys[i].position = Vector2(8.0 + i * pitch, 6.0 if _on_ring else 10.0)
		keys[i].size = RING_KEY if _on_ring else Vector2(KEY, KEY)
	settings_key.skin = RefKey.Finish.DISC if _on_ring else RefKey.Finish.PLATE
	settings_key.position = Vector2(242, 0) if _on_ring else Vector2(8.0 + 4 * pitch, 10)
	settings_key.size = Vector2(52, 52) if _on_ring else Vector2(KEY, KEY)


func _draw() -> void:
	if _on_ring:
		RingPaint.capsule(self, Rect2(0, 0, RING_KEY.x * 4 + 16.0, 52))
		return
	RefPaint.steel_plate(self, Rect2(Vector2.ZERO, size), false, true)
