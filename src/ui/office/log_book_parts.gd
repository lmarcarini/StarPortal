class_name LogBookParts
extends RefCounted
## The controls of the Log book (M19-05): its clipped page, the FIND field, the invisible
## buttons over tabs and rows, a dial's glyph strip, the Up and Down links between rows and the
## thin scroll bar. Built and drawn here so LogBook keeps to what the book does.
## Bible: docs/content/m19-factions-and-log.md section 4

const _FIND_WIDTH: float = 460.0
const _FIND_HEIGHT: float = 40.0
const _STRIP_GLYPH: int = 20


## Adds [param page] to [param book] over [param rect], clipping what is drawn on it.
static func build_page(book: Control, page: Control, rect: Rect2) -> void:
	page.name = "Page"
	page.clip_contents = true
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	page.position = rect.position
	page.size = rect.size
	book.add_child(page)


## Adds the FIND field [param find] to [param book] at the foot of [param cover].
static func build_find(book: Control, find: LineEdit, cover: Rect2) -> void:
	find.name = "Find"
	find.placeholder_text = &"LOG_BOOK_FIND_HINT"
	find.position = Vector2(cover.position.x + 16.0, cover.end.y - _FIND_HEIGHT - 20.0)
	find.size = Vector2(_FIND_WIDTH, _FIND_HEIGHT)
	var box := StyleBoxFlat.new()
	box.bg_color = DeskPaint.SHEET
	box.border_color = DeskPaint.INK_DIM
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.content_margin_left = 72.0
	box.content_margin_right = 10.0
	var focus: StyleBoxFlat = box.duplicate()
	focus.border_color = LogBookPaint.AMBER
	focus.set_border_width_all(2)
	find.add_theme_stylebox_override(&"normal", box)
	find.add_theme_stylebox_override(&"focus", focus)
	find.add_theme_color_override(&"font_color", DeskPaint.INK)
	find.add_theme_color_override(&"font_placeholder_color", DeskPaint.INK_DIM)
	find.add_theme_font_override(&"font", RefText.MONO)
	find.add_theme_font_size_override(&"font_size", 16)
	find.draw.connect(
		func() -> void:
			RefText.make(RefText.LABEL, 15, DeskPaint.INK_DIM, 2.0).draw(
				find, Vector2(14.0, find.size.y * 0.5), find.tr(&"LOG_BOOK_FIND").to_upper(), "lm"
			)
	)
	book.add_child(find)


## A flat button that draws nothing and redraws [param owner] on hover and focus.
static func invisible_button(owner: CanvasItem) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_ALL
	RefKeyLook.clear_boxes(button)
	for event: Signal in [
		button.mouse_entered, button.mouse_exited, button.focus_entered, button.focus_exited
	]:
		event.connect(owner.queue_redraw)
	return button


## Puts the glyph strip of [param line]'s dialed address at the right of [param row].
static func add_strip(row: Button, line: LogBookLine) -> void:
	var strip := AddressStrip.new()
	strip.name = "Strip"
	strip.icon_size = _STRIP_GLYPH
	row.add_child(strip)
	strip.setup(line.address)
	strip.modulate = Color(0.25, 0.24, 0.2)
	var key: float = 0.0
	if line.open != LogBookRules.OPEN_NONE:
		key = LogBookPaint.OPEN_KEY_SIZE.x + LogBookPaint.OPEN_KEY_INSET
	# Held by its right end: the glyphs may take their width only once the row is on the page.
	strip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	strip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	strip.offset_right = -28.0 - key
	strip.offset_left = strip.offset_right
	strip.offset_top = (LogBookPaint.ROW - _STRIP_GLYPH) * 0.5
	strip.offset_bottom = strip.offset_top + _STRIP_GLYPH


## Links Up and Down through [param rows]: the first goes Up to [param tab], the last Down to
## [param find], and they come back.
static func link_rows(rows: Array[Button], tab: Button, find: LineEdit) -> void:
	tab.focus_neighbor_bottom = NodePath() if rows.is_empty() else tab.get_path_to(rows[0])
	find.focus_neighbor_top = find.get_path_to(tab if rows.is_empty() else rows[-1])
	for i: int in rows.size():
		var up: Control = tab if i == 0 else rows[i - 1]
		var down: Control = find if i == rows.size() - 1 else rows[i + 1]
		rows[i].focus_neighbor_top = rows[i].get_path_to(up)
		rows[i].focus_neighbor_bottom = rows[i].get_path_to(down)


## Draws a thin scroll bar at the right of [param page] for [param scroll] of [param height].
static func scroll_bar(page: Control, scroll: float, height: float) -> void:
	if height <= page.size.y:
		return
	var track: Rect2 = Rect2(page.size.x - 8.0, 6.0, 4.0, page.size.y - 12.0)
	page.draw_rect(track, Color(0, 0, 0, 0.10))
	var length: float = maxf(24.0, track.size.y * page.size.y / height)
	var top: float = track.position.y + (track.size.y - length) * scroll / (height - page.size.y)
	page.draw_rect(Rect2(track.position.x, top, 4.0, length), DeskPaint.INK_DIM)
