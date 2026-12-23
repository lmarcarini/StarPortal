class_name CommandRow
extends PanelContainer
## One ledger line of the Finances folder (docs/content/m27-daily-rhythm.md section 4): a name and
## two right-aligned figures (a money line: per day and per 30 days, or a cause: its date and
## words, then the change). A focusable row takes the D-pad and the mouse: (A), Enter or a
## click emits [signal activated]; its tooltip shows the same breakdown on hover.
## Bible: docs/content/m27-daily-rhythm.md section 4

## Emitted when the row takes focus.
signal chosen(row: CommandRow)
## Emitted on (A), Enter or a click.
signal activated(row: CommandRow)

## Height of a row, in pixels.
const HEIGHT: int = 36
## Widths of the two figure columns.
const FIGURE_WIDTHS: Array[int] = [110, 130]
## Font size of the rows.
const FONT_SIZE: int = 18

## What the row stands for (the index of its money line or cause), set by its owner.
var index: int = -1
## True while this line's breakdown is open beside the list.
var selected: bool = false:
	set(value):
		selected = value
		queue_redraw()
var _name: Label = _label(0)
var _first: Label = _figure(FIGURE_WIDTHS[0])
var _second: Label = _figure(FIGURE_WIDTHS[1])


func _init(focusable: bool = true) -> void:
	custom_minimum_size.y = HEIGHT
	focus_mode = FOCUS_ALL if focusable else FOCUS_NONE
	mouse_filter = MOUSE_FILTER_STOP if focusable else MOUSE_FILTER_IGNORE
	var padding := StyleBoxEmpty.new()
	padding.content_margin_left = 6.0
	padding.content_margin_right = 6.0
	add_theme_stylebox_override(&"panel", padding)
	var box := HBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 12)
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	for part: Label in labels():
		box.add_child(part)
	add_child(box)
	focus_entered.connect(_on_focus)
	for event: Signal in [focus_exited, mouse_entered, mouse_exited]:
		event.connect(queue_redraw)


## Shows [param name] with the figures [param first] and [param second] ("" hides one).
func show_texts(name: String, first: String, second: String) -> void:
	_name.text = name
	_first.text = first
	_first.visible = not first.is_empty()
	_second.text = second
	_second.visible = not second.is_empty()


## Writes the line in [param ink], in bold when [param bold] (the net).
func set_ink(ink: Color, bold: bool = false) -> void:
	_name.add_theme_font_override(&"font", RefText.LABEL if bold else RefText.LABEL_MEDIUM)
	for figure: Label in [_first, _second]:
		figure.add_theme_font_override(&"font", RefText.MONO_BOLD if bold else RefText.MONO)
	for label: Label in labels():
		label.add_theme_color_override(&"font_color", ink)


## Returns the row's labels: name, first figure, second figure.
func labels() -> Array[Label]:
	return [_name, _first, _second]


## Returns the shown texts, left to right.
func texts() -> Array[String]:
	var found: Array[String] = []
	for label: Label in labels():
		if label.visible:
			found.append(label.text)
	return found


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		accept_event()
		activated.emit(self)
	elif event.is_action_pressed(&"ui_accept"):
		accept_event()
		activated.emit(self)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_line(Vector2(0, size.y - 1), Vector2(size.x, size.y - 1), Color(DeskPaint.INK, 0.15), 1.0)
	if focus_mode == FOCUS_NONE:
		return
	if selected:
		draw_rect(rect, Color(RefPaint.AMBER, 0.22))
	elif get_global_rect().has_point(get_global_mouse_position()):
		draw_rect(rect, Color(DeskPaint.INK, 0.06))
	if has_focus(true):
		draw_rect(rect.grow(-1.0), DeskPaint.INK, false, 2.0)


func _on_focus() -> void:
	queue_redraw()
	chosen.emit(self)


static func _figure(width: int) -> Label:
	var label: Label = _label(width)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_override(&"font", RefText.MONO)
	label.add_theme_font_size_override(&"font_size", FONT_SIZE - 2)
	return label


static func _label(width: int) -> Label:
	var label := Label.new()
	label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	label.custom_minimum_size.x = width
	label.size_flags_vertical = SIZE_SHRINK_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	return label
