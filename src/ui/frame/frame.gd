class_name Frame
extends Control
## The Ring overlay, over every station (interface-reference.md section 4; owner, 2026-12-25):
## the half Ring at the bottom centre with the time, the charge and the four stations; readings
## top left and the power warning beside them, only while the power is wrong; pause, speed and
## settings top right, the phone under them while it rings; alerts down the left edge. No bars:
## the scene fills the window behind. Wider windows add space between the groups; nothing
## stretches. Redraws on EventBus signals and on [method bind]. Reads state only.
## Bible: docs/content/interface-reference.md section 4

## Asks the shell to show [param view_id], on [param sub_tab] when not empty.
signal open_view(view_id: StringName, sub_tab: StringName)
## The player chose [param entry] in the alert list (the shell selects its target).
signal alert_chosen(entry: AlertEntry)
## The wire asks the shell to run [param step] (&"rescue", &"report") for [param card].
signal wire_step(step: StringName, card: WireCardData)
## The wire's stack was pressed: open the full log.
signal log_requested
## The settings key was pressed.
signal settings_requested

const _TIME_BAR_SCENE: PackedScene = preload("res://src/ui/time_bar/time_bar.tscn")
## Where the incursion strip hangs, and the shell's rescue entries from the wire's corner.
const _STRIP_Y: float = 84.0
const _EXTRAS: Vector2 = Vector2(130, 436)

## The clock, speed actions (Space, the shoulders) and call logic; hidden, nothing of it shows.
var time_bar: TimeBar = _TIME_BAR_SCENE.instantiate() as TimeBar
## The readings.
var resources_plate := ResourcesPlate.new()
var call_plate := CallPlate.new()
var speed_plate := SpeedPlate.new()
## The power warning plate (only while the power is wrong).
var power_plate := PowerAlarmPlate.new()
## The readings' buttons (drawn by the resources plate).
var money_label: MoneyLabel = resources_plate.money_label
var beds_readout: Button = resources_plate.beds_readout
var power_readout: Button = resources_plate.power_readout
## The alerts the wire reads (a model: never shown).
var alert_list := AlertList.new()
## The wire: event cards with their action keys.
var wire := Wire.new()
## The four station keys, on the Ring.
var station_keys := StationKeys.new()
## The incursion strip and alarm look.
var alarm_strip := AlarmStrip.new()
## The half Ring at the bottom.
var ring := RingHub.new()

var _state: GameState = null
var _extras: VBoxContainer = VBoxContainer.new()


func _init() -> void:
	name = &"Frame"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	time_bar.visible = false
	for child: Control in [time_bar, resources_plate, power_plate, call_plate, speed_plate]:
		add_child(child)
	resources_plate.open_view.connect(open_view.emit)
	power_plate.open_view.connect(open_view.emit)
	call_plate.setup(time_bar.get_call_button())
	speed_plate.settings_requested.connect(settings_requested.emit)
	add_child(alarm_strip)
	alert_list.visible = false
	add_child(alert_list)
	ring.gate_requested.connect(open_view.emit.bind(ViewSwitcher.GATE_ROOM, &""))
	for child: Control in [wire, _extras, ring, station_keys]:
		add_child(child)
	wire.open_view.connect(open_view.emit)
	wire.entry_chosen.connect(_on_alert_chosen)
	wire.step_requested.connect(wire_step.emit)
	wire.log_requested.connect(log_requested.emit)


func _ready() -> void:
	for button: Button in time_bar.get_buttons():
		button.focus_mode = Control.FOCUS_NONE
	resized.connect(_layout)
	_layout()


## While a screen covers the station whole (CoverShield.covered), the frame is hidden under it
## and takes no hovers or clicks.
func _process(_delta: float) -> void:
	var want: Control.MouseBehaviorRecursive = (
		Control.MOUSE_BEHAVIOR_DISABLED
		if CoverShield.covered(get_tree())
		else Control.MOUSE_BEHAVIOR_INHERITED
	)
	if mouse_behavior_recursive != want:
		mouse_behavior_recursive = want


func _enter_tree() -> void:
	for signal_name: StringName in _redraw_signals():
		EventBus.connect(signal_name, _on_event)
	EventBus.tick_advanced.connect(_on_tick)


func _exit_tree() -> void:
	for signal_name: StringName in _redraw_signals():
		EventBus.disconnect(signal_name, _on_event)
	EventBus.tick_advanced.disconnect(_on_tick)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## Reads [param simulation]'s state (after a start or a load) and redraws every plate.
func bind(simulation: Simulation) -> void:
	_state = simulation.state
	resources_plate.bind(_state)
	alert_list.bind(_state)
	wire.bind(simulation, alert_list)
	refresh()


## Redraws every plate from the bound state.
func refresh() -> void:
	if _state == null:
		return
	resources_plate.show_state(_state)
	if time_bar.is_node_ready():
		time_bar.refresh()
	_refresh_live()


## Puts [param control] under the wire's +N key (the shell's rescue entries).
func add_after_clock(control: Control) -> void:
	_extras.add_child(control)


## The buttons in focus order: the speed keys, [param extra], the call plate, the resource
## cells, the wire's keys, then the station keys.
func get_focus_buttons(extra: Array[Button]) -> Array[Button]:
	var buttons: Array[Button] = speed_plate.get_buttons()
	buttons.append_array(extra)
	if call_plate.is_waiting():
		buttons.append(call_plate)
	buttons.append_array(resources_plate.get_buttons())
	buttons.append(power_plate)
	buttons.append_array(wire.get_keys())
	buttons.append_array(ring.get_buttons())
	buttons.append_array(station_keys.get_buttons())
	return buttons.filter(func(b: Button) -> bool: return b.visible)


func _layout() -> void:
	var regions: Dictionary[Control, StringName] = {
		resources_plate: &"readings",
		power_plate: &"power_alarm",
		speed_plate: &"speed",
		call_plate: &"call",
		wire: &"alerts",
		ring: &"ring",
	}
	for control: Control in regions:
		RingLayout.place(control, regions[control], size.x)
	station_keys.position = RingLayout.centre(size.x)
	station_keys.size = Vector2.ZERO
	_extras.position = wire.position + _EXTRAS
	alarm_strip.reset_size()
	alarm_strip.position = Vector2((size.x - alarm_strip.size.x) * 0.5, _STRIP_Y)


func _on_alert_chosen(entry: AlertEntry) -> void:
	open_view.emit(entry.view_id, entry.sub_tab)
	alert_chosen.emit(entry)


func _refresh_live() -> void:
	resources_plate.show_power(_state)
	power_plate.show_state(_state)
	station_keys.set_blackout(PowerAlarm.is_blackout(_state))
	alarm_strip.show_state(_state)
	call_plate.refresh()
	speed_plate.refresh()
	ring.show_state(
		_state,
		resources_plate.get_charge_lamp(),
		resources_plate.get_charge_hint(),
		resources_plate.get_charge_need()
	)


static func _redraw_signals() -> Array[StringName]:
	return [
		&"budget_changed",
		&"day_started",
		&"room_built",
		&"room_demolished",
		&"staff_changed",
		&"power_allocation_changed",
		&"address_book_changed",
		&"research_done",
		&"dial_started",
		&"dial_resolved",
		&"wormhole_closed",
		&"incoming_wormhole",
		&"incoming_answered",
		&"incoming_ignored",
		&"game_loaded",
		&"incursion_warning",
		&"incursion_breached",
		&"incursion_ended",
		&"speed_changed",
		&"paused_changed",
		&"contact_pending",
		&"call_missed",
		&"conversation_started",
		&"conversation_ended",
	]


func _on_event(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	refresh()


func _on_tick(_tick: int) -> void:
	if _state != null:
		_refresh_live()
