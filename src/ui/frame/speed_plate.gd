class_name SpeedPlate
extends Control
## The top bar's speed plate (interface-reference.md section 4, top_speed): five 40 px keys,
## pause, one key per speed (1×, 3×, 10×, each labelled with its speed) and settings. The key
## of the current speed is amber, so the player always sees how fast time runs. A speed key
## runs the clock at its speed, resuming a paused clock; a speed key above the slow speed
## also overrides a slow the player may override.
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

var pause_key: RefKey = RefKey.new()
## One key per entry of SPEED_INDICES, in the same order.
var speed_keys: Array[RefKey] = []
var settings_key: RefKey = RefKey.new()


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
	var x: float = 8.0
	for key: RefKey in keys:
		key.position = Vector2(x, 10)
		key.size = Vector2(KEY, KEY)
		add_child(key)
		x += KEY + GAP


func _ready() -> void:
	pause_key.set_help("FRAME_PAUSE")
	for i: int in speed_keys.size():
		speed_keys[i].set_help(_SPEED_HELP[i])
	settings_key.set_help("FRAME_SETTINGS")


## The label of the key for SimClock.SPEEDS[[param index]]: "1×", "3×", "10×".
static func speed_label(index: int) -> String:
	var speed: float = SimClock.SPEEDS[index]
	if is_equal_approx(speed, roundf(speed)):
		return "%d×" % roundi(speed)
	return "%s×" % String.num(speed, 1)


## Runs the clock at SimClock.SPEEDS[[param index]]: resumes a paused clock (while a hold
## lasts, the clock runs when it ends) and, when [param index] is above the slow speed,
## overrides a slow the player may override.
func select_speed(index: int) -> void:
	var simulation: Simulation = SimClock.simulation
	if simulation == null:
		return
	var clock: ClockState = simulation.state.clock
	if index > _slow_index(simulation) and TimeControl.can_override(clock):
		simulation.submit(OverrideSlowCommand.create())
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


func _draw() -> void:
	RefPaint.steel_plate(self, Rect2(Vector2.ZERO, size), false, true)


static func _slow_index(simulation: Simulation) -> int:
	var balance: BalanceConfig = simulation.state.balance
	return ClockState.NORMAL_SPEED_INDEX if balance == null else balance.slow_speed_index
