class_name ResourcesPlate
extends Control
## The readings, top left (interface-reference.md section 4, ring_readings): funds with the
## day's change, beds taken over beds built, and MW allocated over the plants' supply, as plain
## words over a soft shade. Each is a button (its own text hidden): hover gives the breakdown, a
## click opens the owning station. It also knows what the Ring's arc shows of the charge: the MWh
## a dial needs and whether there is enough ([ChargeLamp]).
## Bible: docs/content/interface-reference.md section 4

## Asks to show [param view_id], on [param sub_tab] when not empty.
signal open_view(view_id: StringName, sub_tab: StringName)

## Cell widths, in pixels.
const WIDTHS: Array[float] = [250.0, 150.0, 200.0]

var money_label := MoneyLabel.new()
var beds_readout := Button.new()
var power_readout := Button.new()

var _state: GameState = null
## The address selected at the Gate (null for none) and the MWh the charge lamp waits for.
var _target: GateAddress = null
var _need: float = ChargeLamp.NO_NEED


func _init() -> void:
	name = &"ResourcesPlate"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for readout: Button in [beds_readout, power_readout]:
		readout.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var targets: Array[Array] = [
		[ViewSwitcher.COMMAND, &""],
		[ViewSwitcher.BASE, &""],
		[ViewSwitcher.BASE, BaseSubTabs.ENERGY],
	]
	for i: int in WIDTHS.size():
		var cell: Button = get_buttons()[i]
		cell.flat = true
		cell.self_modulate = Color(1, 1, 1, 0)
		cell.custom_minimum_size = Vector2.ZERO
		cell.pressed.connect(open_view.emit.bind(targets[i][0], targets[i][1]))
		cell.focus_entered.connect(queue_redraw)
		cell.focus_exited.connect(queue_redraw)
		add_child(cell)
	_place_cells()


func _ready() -> void:
	var hints: Array[String] = ["FRAME_FUNDS_HINT", "FRAME_BEDS_HINT", "FRAME_POWER_HINT"]
	for i: int in hints.size():
		HoverCard.attach(get_buttons()[i], hints[i])


## Binds [param state] (after a start or a load).
func bind(state: GameState) -> void:
	_state = state
	show_state(state)


## Sets every cell from [param state].
func show_state(state: GameState) -> void:
	money_label.show_budget(state.budget.funds_k)
	money_label.show_net(TopBarText.net_per_day(state))
	beds_readout.text = TopBarText.beds_text(state)
	_need = ChargeLamp.need_mwh(state, _target)
	show_power(state)


## Sets the power cell from [param state]: it changes with the clock.
func show_power(state: GameState) -> void:
	power_readout.text = TopBarText.power_text(state)
	queue_redraw()


## The charge lamp answers for a dial to [param address] (null: the cheapest known address).
func set_dial_target(address: GateAddress) -> void:
	_target = address
	if _state != null:
		show_state(_state)


## Whether the charge is enough to dial (NONE before Gate calibration).
func get_charge_lamp() -> ChargeLamp.Look:
	return ChargeLamp.Look.NONE if _state == null else ChargeLamp.look_of(_state, _need)


## The MWh the lamp waits for; below 0 when nothing can be dialled.
func get_charge_need() -> float:
	return _need


## The cell buttons in focus order.
func get_buttons() -> Array[Button]:
	return [money_label, beds_readout, power_readout]


## The hover line of the Ring's charge: once Gate calibration is done, also the MWh it waits for,
## or that the capacitors can never hold that much.
func get_charge_hint() -> String:
	if get_charge_lamp() == ChargeLamp.Look.NONE or _need < 0.0:
		return "FRAME_CHARGE_HINT"
	var key: StringName = (
		&"FRAME_CHARGE_HINT_ANY" if _target == null else &"FRAME_CHARGE_HINT_SELECTED"
	)
	if ChargeLamp.is_over_capacity(_state, _need):
		key = &"FRAME_CHARGE_HINT_OVER"
	return tr(key).format({"need": ceili(_need)})


func _place_cells() -> void:
	var x: float = 0.0
	for i: int in WIDTHS.size():
		var cell: Button = get_buttons()[i]
		cell.position = Vector2(x, 0)
		cell.size = Vector2(WIDTHS[i], 60)
		x += WIDTHS[i]


func _draw() -> void:
	if _state == null:
		return
	var cells: Array[ResourceCell] = ResourceCell.of(_state)
	var x: float = 0.0
	for i: int in WIDTHS.size():
		cells[i].draw(self, x + 14.0)
		if get_buttons()[i].has_focus(true):
			RefPaint.outline(
				self, Rect2(x + 3, 3, WIDTHS[i] - 6, size.y - 6), RefPaint.AMBER_HI, 2.0
			)
		x += WIDTHS[i]
