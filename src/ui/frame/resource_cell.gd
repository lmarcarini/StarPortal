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


## The cells of [param state]: funds and beds.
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
	return [funds, beds]


## Draws the cell with its left edge at [param x] on [param item] (60 px high).
func draw(item: CanvasItem, x: float) -> void:
	RefIcons.draw(item, icon, Rect2(x + 17, 17, 26, 26), icon_ink)
	var big: RefText = RefText.make(RefText.MONO_BOLD, 24, value_ink)
	big.draw(item, Vector2(x + 54, 30), value, "lm")
	var small: RefText = RefText.make(RefText.MONO, 16, delta_ink)
	small.draw(item, Vector2(x + 60 + big.width(value), 32), delta, "lm")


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
