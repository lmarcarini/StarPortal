class_name LogBookPaint
extends RefCounted
## The Log book's drawing (M19-05): the cloth cover, the divider tabs with their counts, the
## ruled page with its red margin, the day bands and the entries (time, group icon, the line
## with its location drawn as a link and its code in a box, and the amber open key). Drawing
## and layout only; the words come from LogBookRules and LogLineText.
## Bible: docs/content/m19-factions-and-log.md section 4

const CLOTH: Color = Color8(30, 44, 80)
const RULE: Color = Color(0.45, 0.55, 0.78, 0.35)
const MARGIN_RED: Color = Color8(196, 64, 52)
const BAND: Color = Color(0.55, 0.48, 0.36, 0.18)
const LINK: Color = Color8(36, 72, 160)
const AMBER: Color = Color8(236, 168, 48)
## Height of an entry and of a day band.
const ROW: float = 40.0
const HEAD: float = 40.0
## Where the time, the red margin, the icon and the line sit across a row.
const TIME_X: float = 20.0
const MARGIN_X: float = 120.0
const ICON_X: float = 136.0
const TEXT_X: float = 176.0
## The open key's size and its distance from the row's right end.
const OPEN_KEY_SIZE: Vector2 = Vector2(100, 26)
const OPEN_KEY_INSET: float = 22.0

const _OPEN_KEYS: Dictionary[StringName, StringName] = {
	LogBookRules.OPEN_REPORT: &"LOG_BOOK_OPEN_REPORT",
	LogBookRules.OPEN_READ: &"LOG_BOOK_OPEN_READ",
	LogBookRules.OPEN_PHOTO: &"LOG_BOOK_OPEN_PHOTO",
}


## The line's face.
static func line_text() -> RefText:
	return RefText.make(RefText.MONO, 17, DeskPaint.INK)


## The code box's face.
static func code_text() -> RefText:
	return RefText.make(RefText.MONO_BOLD, 13, DeskPaint.INK)


## Draws the cloth cover over [param rect].
static func cover(item: CanvasItem, rect: Rect2) -> void:
	DeskPaint.shadow(item, rect)
	item.draw_rect(rect, CLOTH)
	item.draw_texture_rect(DeskPaint.PAPER, rect, true, Color(1, 1, 1, 0.08))
	item.draw_rect(rect.grow(-6.0), Color(1, 1, 1, 0.08), false, 2.0)


## Draws the divider tab of [param group] in [param rect] with [param count], raised when
## [param open].
static func tab(item: CanvasItem, rect: Rect2, group: StringName, count: int, open: bool) -> void:
	var shown: Rect2 = rect if open else Rect2(rect.position + Vector2(0, 8), rect.size)
	DeskPaint.sheet(item, shown, DeskPaint.MANILA if open else Color8(190, 160, 108))
	var x: float = shown.position.x + 12.0
	if group != &"all":
		item.draw_rect(Rect2(shown.position + Vector2(12, 16), Vector2(12, 12)), _colour(group))
		x += 20.0
	var label: String = _tr(StringName("LOG_BOOK_TAB_" + String(group).to_upper()))
	var figures: RefText = RefText.make(RefText.MONO_BOLD, 15, DeskPaint.INK)
	var y: float = shown.position.y + 22.0
	figures.draw(item, Vector2(shown.end.x - 10.0, y), str(count), "rm")
	var room: float = shown.end.x - 18.0 - figures.width(str(count)) - x
	var name_style: RefText = RefText.make(RefText.LABEL, 16, DeskPaint.INK, 1.0)
	RefFit.draw_name(item, Vector2(x, y), name_style, label.to_upper(), room)


## Draws the ruled paper of [param page] (the clip of the scrolled content, at its own origin)
## scrolled by [param scroll].
static func paper(item: CanvasItem, page: Vector2, scroll: float) -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, page)
	item.draw_rect(rect, DeskPaint.SHEET)
	item.draw_texture_rect(DeskPaint.PAPER, rect, true, Color(1, 1, 1, 0.35))
	var y: float = ROW - fposmod(scroll, ROW)
	while y < page.y:
		item.draw_line(Vector2(0, y), Vector2(page.x, y), RULE, 1.0)
		y += ROW
	item.draw_line(Vector2(MARGIN_X, 0), Vector2(MARGIN_X, page.y), MARGIN_RED, 1.5)


## Draws the band of day [param day] at the top [param y] of a page [param width] wide.
static func day_band(item: CanvasItem, y: float, width: float, day: int) -> void:
	var band: Rect2 = Rect2(0, y + 6.0, width, HEAD - 8.0)
	item.draw_rect(band, DeskPaint.SHEET)
	item.draw_rect(band, BAND)
	RefText.make(RefText.MONO_BOLD, 16, DeskPaint.INK, 3.0).draw(
		item, Vector2(TIME_X, y + HEAD * 0.5 + 2.0), LogBookRules.day_heading(day), "lm"
	)


## Draws [param entry_value] in the row [param rect]: its time, its group icon and its worded
## [param line] (laid out), the location named in it drawn as a link with its code in a box.
## Returns the rect of the location's name and code, empty when none.
static func entry(item: CanvasItem, rect: Rect2, entry_value: LogEntry, line: LogBookLine) -> Rect2:
	var mid: float = rect.position.y + ROW * 0.5
	RefText.make(RefText.MONO_BOLD, 15, DeskPaint.INK_DIM).draw(
		item, Vector2(rect.position.x + TIME_X, mid), LogBookRules.time_of(entry_value.tick), "lm"
	)
	var group: StringName = LogBookRules.group_of(entry_value.kind)
	var icon: Rect2 = Rect2(rect.position.x + ICON_X, mid - 11.0, 22.0, 22.0)
	var icon_id: StringName = LogBookRules.ICONS.get(group, &"list")
	RefIcons.draw(item, icon_id, icon, _colour(group))
	var link: Rect2 = Rect2()
	for i: int in line.words.size():
		var at: Vector2 = Vector2(
			rect.position.x + TEXT_X + line.places[i].x, mid + line.places[i].y * ROW
		)
		var drawn: Rect2 = _word(item, at, line, i)
		if line.styles[i] != LogBookLine.Style.PLAIN:
			link = drawn if link.size == Vector2.ZERO else link.merge(drawn)
	return link


## The width the line of [param line] may take in a page [param width] wide.
static func text_width(width: float, line: LogBookLine) -> float:
	return width - TEXT_X - line.reserve


## Draws the amber open key of [param open] in [param rect], lit when [param hot].
static func open_key(item: CanvasItem, rect: Rect2, open: StringName, hot: bool) -> void:
	if open == LogBookRules.OPEN_NONE:
		return
	item.draw_rect(rect, AMBER.lightened(0.15) if hot else AMBER)
	item.draw_rect(rect, Color8(120, 74, 10), false, 1.5)
	RefText.make(RefText.LABEL, 15, DeskPaint.INK, 1.0).draw(
		item, rect.get_center(), _tr(_OPEN_KEYS[open]).to_upper() + " →", "mm"
	)


## The open key's rect in the row [param rect].
static func key_rect(rect: Rect2) -> Rect2:
	var top: float = rect.position.y + (rect.size.y - OPEN_KEY_SIZE.y) * 0.5
	return Rect2(Vector2(rect.end.x - OPEN_KEY_INSET - OPEN_KEY_SIZE.x, top), OPEN_KEY_SIZE)


## Draws word [param i] of [param line] at [param at] (left, middle); returns its rect.
static func _word(item: CanvasItem, at: Vector2, line: LogBookLine, i: int) -> Rect2:
	var text: String = line.words[i]
	match line.styles[i]:
		LogBookLine.Style.CODE:
			var box: Rect2 = Rect2(at.x, at.y - 11.0, code_text().width(text) + 12.0, 22.0)
			item.draw_rect(box, DeskPaint.INK, false, 1.5)
			code_text().draw(item, box.get_center(), text, "mm")
			return box
		LogBookLine.Style.LINK:
			var link: RefText = line_text().tinted(DeskPaint.INK_DIM if line.unnamed else LINK)
			link.draw(item, at, text, "lm")
			var w: float = link.width(text)
			if not line.unnamed:
				item.draw_line(at + Vector2(0, 11), at + Vector2(w, 11), LINK, 1.0)
			return Rect2(at.x, at.y - 14.0, w, 28.0)
	line_text().draw(item, at, text, "lm")
	return Rect2()


static func _colour(group: StringName) -> Color:
	return LogBookRules.COLOURS.get(group, DeskPaint.INK_DIM)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
