class_name ResourceCell
extends RefCounted
## One of the readings: icon, value and delta (or unit) with their colours,
## read from the state (pure) and drawn at a cell's left edge
## with no plate.
## Bible: docs/content/interface-reference.md section 4 (ring_readings)

var icon: StringName = &""
var icon_ink: Color = RefPaint.TEXT
var value: String = ""
var value_ink: Color = RefPaint.TEXT
var delta: String = ""
var delta_ink: Color = RefPaint.DIM


## The cells of [param state]: funds, beds and power (the charge is the Ring's arc).
static func of(state: GameState) -> Array[ResourceCell]:
	var net: int = TopBarText.net_per_day(state)
	var funds: ResourceCell = _make(&"funds", MoneyLabel.format_k(state.budget.funds_k), net)
	funds.delta = "%s/d" % _signed(net)
	if state.budget.funds_k < 0:
		funds.value_ink = RefPaint.RED
	var beds: ResourceCell = _make(&"bed", TopBarText.beds_text(state), 0)
	var free: int = StaffRules.beds_free(state)
	if free <= 0:
		beds.value_ink = RefPaint.RED if free < 0 else RefPaint.AMBER
	return [funds, beds, _power(state)]


## MW switched on over the plants' supply; red when over it (or with no plant running).
static func _power(state: GameState) -> ResourceCell:
	var cell: ResourceCell = _make(&"power", TopBarText.power_text(state), 0)
	cell.icon_ink = RefPaint.AMBER
	cell.delta = "MW"
	if PowerAlarm.of(state) != PowerAlarm.NONE:
		cell.value_ink = RefPaint.RED
	return cell


## Draws the cell on [param item] with its left edge at [param x]. The money needs no icon beside
## its $.
func draw(item: CanvasItem, x: float) -> void:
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
