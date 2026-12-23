class_name LedgerSheet
extends Button
## The ledger on the Office desk (owner, 2026-12-16): one small sheet with FUNDS, the balance,
## today's net change and a plot of the last 30 daily balances, with a folded corner. A click
## opens the full breakdown of money in and out (the Command folder). Reads state only.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Fold of the corner, in pixels.
const FOLD: float = 34.0

var _funds_k: int = 0
var _net_k: int = 0
var _history: Array[int] = []


func _init() -> void:
	name = &"LedgerSheet"
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())


func _ready() -> void:
	HoverCard.attach(self, "DESK_LEDGER_HINT")


## Reads the funds, today's net and the balance history of [param state].
func show_state(state: GameState) -> void:
	_funds_k = state.budget.funds_k
	_net_k = TopBarText.net_per_day(state)
	_history = state.committee.funds_history.duplicate()
	text = MoneyLabel.format_k(_funds_k)
	queue_redraw()


## The balances plotted, oldest first.
func get_plotted() -> Array[int]:
	return _history.slice(maxi(0, _history.size() - FundsSparkline.SLOTS))


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	DeskPaint.sheet(self, rect)
	for y: float in range(120, int(size.y) - 40, 18):
		draw_line(Vector2(14, y), Vector2(size.x - 14, y), Color(0.3, 0.4, 0.6, 0.18), 1.0)
	var title: RefText = RefText.make(RefText.LABEL, 22, DeskPaint.INK, 3.0)
	title.draw(self, Vector2(16, 30), tr(&"DESK_FUNDS"), "lm")
	var funds_ink: Color = DeskPaint.INK_RED if _funds_k < 0 else DeskPaint.INK
	var big: RefText = RefText.make(RefText.MONO_BOLD, 32, funds_ink)
	big.draw(self, Vector2(16, 80), MoneyLabel.format_k(_funds_k), "lm")
	var net_ink: Color = DeskPaint.INK_GREEN if _net_k >= 0 else DeskPaint.INK_RED
	RefText.make(RefText.MONO_BOLD, 18, net_ink).draw(
		self, Vector2(16, 116), TopBarText.net_text(_net_k), "lm"
	)
	_draw_plot(Rect2(16, 150, size.x - 32, size.y - 220))
	RefText.make(RefText.MONO, 14, DeskPaint.INK_DIM).draw(
		self, Vector2(16, size.y - 44), tr(&"DESK_30_DAYS"), "lm"
	)
	DeskPaint.folded_corner(self, rect, FOLD)
	if has_focus(true):
		RefPaint.outline(self, rect.grow(3.0), RefPaint.AMBER_HI, 2.0)


func _draw_plot(box: Rect2) -> void:
	var values: Array[int] = get_plotted()
	if values.size() < 2:
		return
	var lowest: int = values.min()
	var highest: int = values.max()
	var low: int = mini(0, lowest)
	var high: int = maxi(low + 1, highest)
	var points: PackedVector2Array = []
	for i: int in values.size():
		var x: float = box.position.x + box.size.x * i / float(values.size() - 1)
		var share: float = (values[i] - low) / float(high - low)
		points.append(Vector2(x, box.end.y - box.size.y * share))
	draw_polyline(points, DeskPaint.INK, 2.0, true)
	draw_circle(points[points.size() - 1], 4.0, DeskPaint.INK_RED)
