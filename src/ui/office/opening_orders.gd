class_name OpeningOrders
extends Button
## The opening orders on the Office's request rail (owner, 2026-12-16): one paper card, GET
## THE RING RUNNING, with a tick box per line of the [OpeningChecklist] that ticks itself as
## it holds. Shown while the checklist is open. A click opens Base › Energy, where the first
## line is done.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Asks to show [param view_id] on [param sub_tab].
signal open_view(view_id: StringName, sub_tab: StringName)

var _done: Array[bool] = []


func _init() -> void:
	name = &"OpeningOrders"
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	pressed.connect(func() -> void: open_view.emit(ViewSwitcher.BASE, BaseSubTabs.ENERGY))


## Reads the checklist of [param state]; hides once it is closed.
func show_state(state: GameState) -> void:
	visible = DeskRules.shows_orders(state)
	var done: Array[bool] = []
	for line: StringName in OpeningChecklist.LINES:
		done.append(OpeningChecklist.is_done(state, line))
	if done != _done:
		_done = done
		queue_redraw()


## Which lines are ticked, in order.
func get_ticks() -> Array[bool]:
	return _done.duplicate()


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	DeskPaint.sheet(self, rect)
	draw_rect(Rect2(size.x * 0.5 - 22, -10, 44, 22), Color8(150, 152, 140))
	RefText.make(RefText.LABEL, 15, DeskPaint.INK_RED, 2.0).draw(
		self, Vector2(18, 30), tr(&"DESK_ORDERS_FROM"), "lm"
	)
	RefText.make(RefText.LABEL, 26, DeskPaint.INK, 2.0).draw(
		self, Vector2(18, 62), tr(&"DESK_ORDERS_TITLE"), "lm"
	)
	draw_line(Vector2(18, 84), Vector2(size.x - 18, 84), DeskPaint.INK, 2.0)
	for i: int in _done.size():
		var y: float = 112 + i * 40
		var box: Rect2 = Rect2(18, y - 12, 24, 24)
		draw_rect(box, DeskPaint.INK, false, 2.0)
		if _done[i]:
			var tick: PackedVector2Array = [
				box.position + Vector2(4, 12),
				box.position + Vector2(10, 19),
				box.position + Vector2(22, 2)
			]
			draw_polyline(tick, DeskPaint.INK_RED, 3.0)
		var line_key: String = "CHECKLIST_" + String(OpeningChecklist.LINES[i]).to_upper()
		var ink: Color = DeskPaint.INK_DIM if _done[i] else DeskPaint.INK
		RefText.make(RefText.MONO, 17, ink).draw(self, Vector2(54, y), tr(line_key), "lm")
	if has_focus(true):
		RefPaint.outline(self, rect.grow(3.0), RefPaint.AMBER_HI, 2.0)
