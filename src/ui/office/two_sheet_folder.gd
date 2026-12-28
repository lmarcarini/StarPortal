class_name TwoSheetFolder
extends Control
## The manila folder the Personnel and Finances views lie in: two sheets, a list on the left
## and the chosen item's page on the right, with divider tabs on its top edge clear of the DESK
## key. Draws only; never takes the mouse.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Width of the file sheet, and the gaps round and between the sheets.
const FILE_WIDTH: float = 350.0
const MARGIN: float = 16.0
const GAP: float = 14.0
## Padding inside a sheet.
const PAD: float = 18.0
## Height of the divider tabs, which stand above the folder.
const TABS_HEIGHT: float = 44.0
## From the folder's top edge to the first line on a sheet.
const SHEET_TOP: int = 26
## Between the text on the left sheet and the text on the right one, and the right one's width.
const COLUMN_GAP: int = roundi(GAP + 2 * PAD)
const COLUMN_WIDTH: float = FILE_WIDTH - 2 * PAD
## The one divider tab of a folder that has no pages to switch.
const TAB: Vector2 = Vector2(168, TABS_HEIGHT)

## The translation key written on the folder's one tab; &"" when a [method tab_strip] stands
## there instead.
var title_key: StringName = &""
## How wide the right sheet is.
var file_width: float = FILE_WIDTH


func _init() -> void:
	name = &"Folder"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Where the tabs and the text of both sheets go, for a window [param width] wide.
static func content(width: float) -> Rect2:
	var folder: Rect2 = DeskBackdrop.folder(width)
	var inner: Rect2 = folder.grow(-MARGIN - PAD)
	var top: float = folder.position.y - TABS_HEIGHT
	return Rect2(inner.position.x, top, inner.size.x, inner.end.y - top)


## Where the text of both sheets goes in a folder with no tab strip, for a window [param width]
## wide.
static func sheets(width: float) -> Rect2:
	var rect: Rect2 = content(width)
	return rect.grow_side(SIDE_TOP, -TABS_HEIGHT - SHEET_TOP)


## Draws the one tab [param key] on the top edge of a folder drawn by [param item].
static func draw_tab(item: CanvasItem, key: StringName) -> void:
	var tab := Rect2(Vector2(DeskLayout.TABS_X - DeskLayout.FOLDER_INSET.x, -TAB.y), TAB)
	DeskPaint.sheet(item, tab, DeskPaint.MANILA)
	var words: String = String(TranslationServer.translate(key))
	RefText.make(RefText.LABEL, 18, DeskPaint.INK, 2.0).draw(item, tab.get_center(), words, "mm")


## Holds [param tabs] over the folder's edge, clear of the DESK key; the text goes under it.
static func tab_strip(tabs: TabBar) -> MarginContainer:
	var strip := MarginContainer.new()
	strip.mouse_filter = MOUSE_FILTER_IGNORE
	var left: float = MARGIN + PAD + DeskLayout.FOLDER_INSET.x
	strip.add_theme_constant_override(&"margin_left", roundi(DeskLayout.TABS_X - left))
	strip.add_theme_constant_override(&"margin_bottom", SHEET_TOP)
	tabs.custom_minimum_size.y = TABS_HEIGHT
	tabs.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	tabs.focus_mode = FOCUS_ALL
	strip.add_child(tabs)
	return strip


## The list's sheet in [param folder], whose right sheet is [param wide].
static func list_sheet(folder: Rect2, wide: float = FILE_WIDTH) -> Rect2:
	var inner: Rect2 = folder.grow(-MARGIN)
	inner.size.x -= wide + GAP
	return inner


## The chosen item's sheet in [param folder], [param wide] pixels wide.
static func file_sheet(folder: Rect2, wide: float = FILE_WIDTH) -> Rect2:
	var inner: Rect2 = folder.grow(-MARGIN)
	return Rect2(Vector2(inner.end.x - wide, inner.position.y), Vector2(wide, inner.size.y))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _draw() -> void:
	var folder := Rect2(Vector2.ZERO, size)
	if not title_key.is_empty():
		draw_tab(self, title_key)
	DeskPaint.sheet(self, folder, DeskPaint.MANILA)
	DeskPaint.sheet(self, list_sheet(folder, file_width))
	DeskPaint.sheet(self, file_sheet(folder, file_width))
