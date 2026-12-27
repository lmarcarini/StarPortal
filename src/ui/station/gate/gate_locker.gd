class_name GateLocker
extends HBoxContainer
## The locker beside NEW ADDRESS at the Gate station: FINDS (a crate, badged with the
## artefacts held; opens the [ArtefactScreen]) and the Drone rebuild key (badged
## with the Drones owned of one; submits OrderDroneCommand, M11-04). Each key hides while it
## means nothing (no artefact to show, no Drone bay); a refusal is the key's hover reason. The
## screen is not the locker's child: its host adds it over the station (same parent).
## Bible: docs/content/interface-rethink.md section 4 (Gate), m4-core-systems.md (artefacts)

var _simulation: Simulation = null
var _holding: IconKey = IconKey.new()
var _order: IconKey = IconKey.new()
var _screen: ArtefactScreen = ArtefactScreen.new()


func _ready() -> void:
	add_theme_constant_override(&"separation", 10)
	_holding.name = "HoldingKey"
	_holding.icon_id = &"crate"
	_holding.set_help("HW_ICON_CRATE")
	_holding.pressed.connect(_screen.open)
	_holding.look = IconKey.Look.DISC
	add_child(_holding)
	_order.name = "DroneOrderKey"
	_order.icon_id = &"drone"
	_order.pressed.connect(order_drone)
	_order.look = IconKey.Look.DISC
	add_child(_order)
	for key: IconKey in [_holding, _order]:
		key.custom_minimum_size = Vector2(44, 44)


## Reads [param simulation].
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_screen.setup(simulation)
	refresh()


## Rereads the state.
func refresh() -> void:
	if _simulation == null:
		return
	var state: GameState = _simulation.state
	var held: int = ArtefactRules.holding(state).size()
	_holding.visible = FixedArtefacts.any(state) or not state.artefacts.items.is_empty()
	_holding.badge_text = str(held) if held > 0 else ""
	_order.visible = DroneRules.has_bay(state)
	_order.badge_text = "%d/%d" % [DroneRules.owned(state), DroneRules.BAY_SIZE]
	var check: CommandResult = OrderDroneCommand.new().validate(state)
	_order.set_state(IconKey.KeyState.READY if check.is_ok else IconKey.KeyState.UNAVAILABLE)
	var reason: String = "GATE_ERR_" + String(check.error_code).to_upper()
	_order.set_help("STATION_ORDER_DRONE" if check.is_ok else reason)


## Stands left of NEW ADDRESS on [param rack], and stays there as its words change.
func stand_by(rack: DestinationRack) -> void:
	if not rack.head_moved.is_connected(stand_by):
		rack.head_moved.connect(stand_by.bind(rack))
		minimum_size_changed.connect(stand_by.bind(rack))
	reset_size()
	position = rack.position + rack.locker_place() - Vector2(size.x, 0)


## Rebuilds the lost Drone.
func order_drone() -> void:
	if _simulation != null:
		_simulation.submit(OrderDroneCommand.new())
	refresh()


## The FINDS key.
func get_holding_key() -> IconKey:
	return _holding


## The MOTH order key.
func get_order_key() -> IconKey:
	return _order


## The artefacts screen (the host adds it to the tree).
func get_screen() -> ArtefactScreen:
	return _screen


func _process(_delta: float) -> void:
	refresh()
