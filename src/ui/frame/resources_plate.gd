class_name ResourcesPlate
extends Control
## The top bar's resources plate (interface-reference.md section 4, top_resources): two
## cells of 240 and 160 px split by a 2 px dark rule, each an icon, the value in mono 24
## and the delta or unit in mono 16 (green rising, red falling, dim for units): funds and
## beds taken over beds built. Power and charge left the top bar (owner, 2026-12-16): they
## are read on the Base's Energy tab and the Gate's charge gauge. Each cell is a button (the
## old readouts, their own text hidden): hover gives the breakdown, a click opens the owning
## station.
## Bible: docs/content/interface-reference.md section 4

## Asks to show [param view_id], on [param sub_tab] when not empty.
signal open_view(view_id: StringName, sub_tab: StringName)

## Cell widths, in pixels.
const WIDTHS: Array[float] = [240.0, 160.0]

var money_label := MoneyLabel.new()
var beds_readout := Button.new()

var _state: GameState = null


func _init() -> void:
	name = &"ResourcesPlate"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	beds_readout.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var targets: Array[Array] = [[ViewSwitcher.COMMAND, &""], [ViewSwitcher.BASE, &""]]
	var x: float = 0.0
	for i: int in WIDTHS.size():
		var cell: Button = get_buttons()[i]
		cell.flat = true
		cell.self_modulate = Color(1, 1, 1, 0)
		cell.position = Vector2(x, 0)
		cell.size = Vector2(WIDTHS[i], 60)
		cell.custom_minimum_size = Vector2.ZERO
		cell.pressed.connect(open_view.emit.bind(targets[i][0], targets[i][1]))
		cell.focus_entered.connect(queue_redraw)
		cell.focus_exited.connect(queue_redraw)
		add_child(cell)
		x += WIDTHS[i]


func _ready() -> void:
	var hints: Array[String] = ["FRAME_FUNDS_HINT", "FRAME_BEDS_HINT"]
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
	queue_redraw()


## The cell buttons in focus order.
func get_buttons() -> Array[Button]:
	return [money_label, beds_readout]


func _draw() -> void:
	RefPaint.steel_plate(self, Rect2(Vector2.ZERO, size), false, true)
	if _state == null:
		return
	var cells: Array[ResourceCell] = ResourceCell.of(_state)
	var x: float = 0.0
	for i: int in cells.size():
		if i > 0:
			draw_line(Vector2(x, 10), Vector2(x, size.y - 10), RefPaint.EDGE, 2.0)
		cells[i].draw(self, x)
		if get_buttons()[i].has_focus(true):
			RefPaint.outline(
				self, Rect2(x + 3, 3, WIDTHS[i] - 6, size.y - 6), RefPaint.AMBER_HI, 2.0
			)
		x += WIDTHS[i]
