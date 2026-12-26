class_name ResourceCell
extends RefCounted
## One cell of the resources plate: icon, value and delta (or unit) with their colours,
## read from the state (pure) and drawn at a cell's left edge.
## Bible: docs/content/interface-reference.md section 4 (top_resources)

var icon: StringName = &""
var icon_ink: Color = RefPaint.TEXT
var value: String = ""
var value_ink: Color = RefPaint.TEXT
var delta: String = ""
var delta_ink: Color = RefPaint.DIM
## The lamp at the cell's right end (the charge cell, once Gate calibration is done).
var lamp: ChargeLamp.Look = ChargeLamp.Look.NONE


## The cells of [param state]: funds, beds, power and charge; [param charge_need] is the MWh
## the charge cell's lamp waits for (ChargeLamp.need_mwh()).
static func of(state: GameState, charge_need: float = ChargeLamp.NO_NEED) -> Array[ResourceCell]:
	var net: int = TopBarText.net_per_day(state)
	var funds: ResourceCell = _make(&"funds", MoneyLabel.format_k(state.budget.funds_k), net)
	funds.delta = "%s/d" % _signed(net)
	if state.budget.funds_k < 0:
		funds.value_ink = RefPaint.RED
	var beds: ResourceCell = _make(&"bed", TopBarText.beds_text(state), 0)
	var free: int = StaffRules.beds_free(state)
	if free <= 0:
		beds.value_ink = RefPaint.RED if free < 0 else RefPaint.AMBER
	return [funds, beds, _power(state), _charge(state, charge_need)]


## MW switched on over the plants' supply; red when over it (or with no plant running).
static func _power(state: GameState) -> ResourceCell:
	var cell: ResourceCell = _make(&"power", TopBarText.power_text(state), 0)
	cell.icon_ink = RefPaint.AMBER
	cell.delta = "MW"
	if PowerAlarm.of(state) != PowerAlarm.NONE:
		cell.value_ink = RefPaint.RED
	return cell


## MWh stored over the capacitors' capacity, dim while there are none, with its lamp.
static func _charge(state: GameState, need: float) -> ResourceCell:
	var cell: ResourceCell = _make(&"charge", TopBarText.charge_text(state), 0)
	cell.icon_ink = RefPaint.AMBER
	cell.delta = "MWh"
	cell.lamp = ChargeLamp.look_of(state, need)
	if PowerRules.capacity_mwh(state) <= 0.0:
		cell.icon_ink = RefPaint.DIM
		cell.value_ink = RefPaint.DIM
	return cell


## Draws the cell with its left edge at [param x] on [param item] ([param width] x 60 px).
func draw(item: CanvasItem, x: float, width: float) -> void:
	RefIcons.draw(item, icon, Rect2(x + 17, 17, 26, 26), icon_ink)
	var big: RefText = RefText.make(RefText.MONO_BOLD, 24, value_ink)
	big.draw(item, Vector2(x + 54, 30), value, "lm")
	var small: RefText = RefText.make(RefText.MONO, 16, delta_ink)
	small.draw(item, Vector2(x + 60 + big.width(value), 32), delta, "lm")
	var at: Vector2 = Vector2(x + width - 26.0, 30)
	if lamp == ChargeLamp.Look.LIT:
		RefPaint.lamp_on(item, at, 8.0, RefPaint.GREEN)
	elif lamp == ChargeLamp.Look.DARK:
		RefPaint.lamp_off(item, at, 8.0, true)


## Draws the cell with no plate, its left edge at [param x]: the Ring overlay's
## reading. The money needs no icon beside its $.
func draw_soft(item: CanvasItem, x: float) -> void:
	if icon == &"funds":
		x -= 36.0
	else:
		RefIcons.draw(item, icon, Rect2(x + 1, 24, 26, 26), Color(0, 0, 0, 0.7))
		RefIcons.draw(item, icon, Rect2(x, 21, 26, 26), icon_ink)
	var big: RefText = RefText.make(RefText.LABEL, 33, value_ink, 1.0)
	big.draw_soft(item, Vector2(x + 36, 34), value, "lm")
	var small: RefText = RefText.make(RefText.LABEL_MEDIUM, 21, delta_ink, 1.0)
	if delta_ink == RefPaint.RED:
		small = small.tinted(Color8(255, 138, 118))
	small.draw_soft(item, Vector2(x + 44 + big.width(value), 37), delta, "lm")


static func _make(id: StringName, text: String, trend: int) -> ResourceCell:
	var cell: ResourceCell = ResourceCell.new()
	cell.icon = id
	cell.value = text
	if trend != 0:
		cell.delta_ink = RefPaint.GREEN if trend > 0 else RefPaint.RED
	return cell


static func _signed(amount: int) -> String:
	if amount > 0:
		return "+%d" % amount
	return "%d" % amount if amount < 0 else "±0"
