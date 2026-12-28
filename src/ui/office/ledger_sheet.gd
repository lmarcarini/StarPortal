class_name LedgerSheet
extends Control
## The ledger on the desk's clipboard (owner, 2026-12-16): FUNDS, the balance, today's net change
## and a plot of the last 30 daily balances. A picture laid on the 3D desk. Reads state only.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Size it is laid out at.
const SIZE: Vector2 = Vector2(300, 416)
const _MARGIN: float = 22.0

var _funds_k: int = 0
var _net_k: int = 0
var _history: Array[int] = []


## Reads the funds, today's net and the balance history of [param state].
func show_state(state: GameState) -> void:
	_funds_k = state.budget.funds_k
	_net_k = TopBarText.net_per_day(state)
	_history = state.committee.funds_history.duplicate()
	queue_redraw()


## The balance as written.
func get_funds_text() -> String:
	return MoneyLabel.format_k(_funds_k)


## The balances plotted, oldest first.
func get_plotted() -> Array[int]:
	return _history.slice(maxi(0, _history.size() - FundsSparkline.SLOTS))


func _draw() -> void:
	DeskPaint.sheet(self, Rect2(Vector2.ZERO, size))
	for y: float in range(172, int(size.y) - 14, 20):
		draw_line(Vector2(14, y), Vector2(size.x - 14, y), Color(0.3, 0.4, 0.6, 0.2), 1.0)
	var title: RefText = RefText.make(RefText.LABEL, 25, DeskPaint.INK, 3.0)
	title.draw(self, Vector2(_MARGIN, 52), tr(&"DESK_FUNDS"), "lm")
	var funds_ink: Color = DeskPaint.INK_RED if _funds_k < 0 else DeskPaint.INK
	var big: RefText = RefText.make(RefText.MONO_BOLD, 42, funds_ink)
	var room: float = size.x - _MARGIN * 2.0
	RefFit.shrunk(big, get_funds_text(), room, 24).draw(
		self, Vector2(_MARGIN, 94), get_funds_text(), "lm"
	)
	var net_ink: Color = DeskPaint.INK_GREEN if _net_k >= 0 else DeskPaint.INK_RED
	RefText.make(RefText.MONO_BOLD, 24, net_ink).draw(
		self, Vector2(_MARGIN, 134), TopBarText.net_text(_net_k), "lm"
	)
	_draw_plot(Rect2(_MARGIN, 182, room, size.y - 250))
	RefText.make(RefText.LABEL_MEDIUM, 20, DeskPaint.INK_DIM).draw(
		self, Vector2(_MARGIN, size.y - 32), tr(&"DESK_30_DAYS"), "lm"
	)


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
	draw_polyline(points, DeskPaint.INK, 3.0, true)
	draw_circle(points[points.size() - 1], 5.0, DeskPaint.INK_RED)
