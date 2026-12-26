class_name ResourcesPlate
extends Control
## The top bar's resources plate (interface-reference.md section 4, top_resources): four
## cells split by 2 px dark rules, each an icon, the value in mono 24 and the delta or unit in
## mono 16 (green rising, red falling, dim for units): funds, beds taken over beds built, MW
## allocated over the plants' supply, and MWh stored over the capacitors' capacity. Power and
## charge left the bar on 2026-12-16 and came back on 2026-12-22 (owner). The charge cell has
## a lamp once Gate calibration is done (ChargeLamp). Each cell is a button (the old readouts,
## their own text hidden): hover gives the breakdown, a click opens the owning station.
## Bible: docs/content/interface-reference.md section 4

## Asks to show [param view_id], on [param sub_tab] when not empty.
signal open_view(view_id: StringName, sub_tab: StringName)

## Cell widths, in pixels.
const WIDTHS: Array[float] = [240.0, 160.0, 200.0, 280.0]
## Cell widths on the Ring overlay: funds, beds and power (the charge is in the Ring).
const RING_WIDTHS: Array[float] = [250.0, 150.0, 200.0]

var money_label := MoneyLabel.new()
var beds_readout := Button.new()
var power_readout := Button.new()
var charge_readout := Button.new()

var _state: GameState = null
## The address selected at the Gate (null for none) and the MWh the charge lamp waits for.
var _target: GateAddress = null
var _need: float = ChargeLamp.NO_NEED
var _charge_card: HoverCard = null
var _on_ring: bool = false


func _init() -> void:
	name = &"ResourcesPlate"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for readout: Button in [beds_readout, power_readout, charge_readout]:
		readout.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var targets: Array[Array] = [
		[ViewSwitcher.COMMAND, &""],
		[ViewSwitcher.BASE, &""],
		[ViewSwitcher.BASE, BaseSubTabs.ENERGY],
		[ViewSwitcher.GATE_ROOM, &""],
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
	_charge_card = HoverCard.attach(charge_readout, "FRAME_CHARGE_HINT")
	_show_charge_hint()


## Binds [param state] (after a start or a load).
func bind(state: GameState) -> void:
	_state = state
	show_state(state)


## Shows funds, beds and power as plain readings ([param on]: the Ring overlay, whose Ring holds
## the charge), or all four cells on the plate.
func set_on_ring(on: bool) -> void:
	_on_ring = on
	_place_cells()
	queue_redraw()


## Sets every cell from [param state].
func show_state(state: GameState) -> void:
	money_label.show_budget(state.budget.funds_k)
	money_label.show_net(TopBarText.net_per_day(state))
	beds_readout.text = TopBarText.beds_text(state)
	_need = ChargeLamp.need_mwh(state, _target)
	show_power(state)
	_show_charge_hint()


## Sets the power and charge cells from [param state]: they change with the clock.
func show_power(state: GameState) -> void:
	power_readout.text = TopBarText.power_text(state)
	charge_readout.text = TopBarText.charge_text(state)
	queue_redraw()


## The charge lamp answers for a dial to [param address] (null: the cheapest known address).
func set_dial_target(address: GateAddress) -> void:
	_target = address
	if _state != null:
		show_state(_state)


## The charge cell's lamp now.
func get_charge_lamp() -> ChargeLamp.Look:
	return ChargeLamp.Look.NONE if _state == null else ChargeLamp.look_of(_state, _need)


## The MWh the lamp waits for; below 0 when nothing can be dialled.
func get_charge_need() -> float:
	return _need


## The charge cell's hover line now.
func get_charge_hint() -> String:
	return _charge_card.get_text()


## The cell buttons in focus order.
func get_buttons() -> Array[Button]:
	return [money_label, beds_readout, power_readout, charge_readout]


## The charge cell's hover line: with a lamp, also the MWh the lamp waits for.
func _show_charge_hint() -> void:
	if _charge_card == null:
		return
	if get_charge_lamp() == ChargeLamp.Look.NONE or _need < 0.0:
		_charge_card.set_text("FRAME_CHARGE_HINT")
		return
	var key: StringName = (
		&"FRAME_CHARGE_HINT_ANY" if _target == null else &"FRAME_CHARGE_HINT_SELECTED"
	)
	_charge_card.set_text(tr(key).format({"need": ceili(_need)}))


func _place_cells() -> void:
	var widths: Array[float] = _widths()
	var x: float = 0.0
	for i: int in WIDTHS.size():
		var cell: Button = get_buttons()[i]
		cell.visible = i < widths.size()
		if not cell.visible:
			continue
		cell.position = Vector2(x, 0)
		cell.size = Vector2(widths[i], 60)
		x += widths[i]


func _widths() -> Array[float]:
	return RING_WIDTHS if _on_ring else WIDTHS


func _draw() -> void:
	if not _on_ring:
		RefPaint.steel_plate(self, Rect2(Vector2.ZERO, size), false, true)
	if _state == null:
		return
	var cells: Array[ResourceCell] = ResourceCell.of(_state, _need)
	var x: float = 0.0
	var widths: Array[float] = _widths()
	for i: int in widths.size():
		if _on_ring:
			cells[i].draw_soft(self, x + 14.0)
		else:
			_draw_cell(cells[i], x, i)
		if get_buttons()[i].has_focus(true):
			RefPaint.outline(
				self, Rect2(x + 3, 3, widths[i] - 6, size.y - 6), RefPaint.AMBER_HI, 2.0
			)
		x += widths[i]


func _draw_cell(cell: ResourceCell, x: float, index: int) -> void:
	if index > 0:
		draw_line(Vector2(x, 10), Vector2(x, size.y - 10), RefPaint.EDGE, 2.0)
	cell.draw(self, x, WIDTHS[index])
