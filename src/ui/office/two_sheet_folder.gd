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


func _init() -> void:
	name = &"Folder"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Where the tabs and the text of both sheets go, for a window [param width] wide.
static func content(width: float) -> Rect2:
	var folder: Rect2 = DeskBackdrop.folder(width)
	var inner: Rect2 = folder.grow(-MARGIN - PAD)
	var top: float = folder.position.y - TABS_HEIGHT
	return Rect2(inner.position.x, top, inner.size.x, inner.end.y - top)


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


## The list's sheet in [param folder].
static func list_sheet(folder: Rect2) -> Rect2:
	var inner: Rect2 = folder.grow(-MARGIN)
	inner.size.x -= FILE_WIDTH + GAP
	return inner


## The chosen item's sheet in [param folder].
static func file_sheet(folder: Rect2) -> Rect2:
	var inner: Rect2 = folder.grow(-MARGIN)
	return Rect2(
		Vector2(inner.end.x - FILE_WIDTH, inner.position.y), Vector2(FILE_WIDTH, inner.size.y)
	)


func _draw() -> void:
	var folder := Rect2(Vector2.ZERO, size)
	DeskPaint.sheet(self, folder, DeskPaint.MANILA)
	DeskPaint.sheet(self, list_sheet(folder))
	DeskPaint.sheet(self, file_sheet(folder))
