class_name PersonnelPaper
extends Control
## The manila folder the Personnel view lies in: two sheets, the staff list on the left and
## the chosen person's file on the right. Draws only; never takes the mouse.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Width of the file sheet, and the gaps round and between the sheets.
const FILE_WIDTH: float = 350.0
const MARGIN: float = 16.0
const GAP: float = 14.0
## Padding inside a sheet.
const PAD: float = 18.0


func _init() -> void:
	name = &"PersonnelPaper"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The staff list's sheet in [param folder].
static func list_sheet(folder: Rect2) -> Rect2:
	var inner: Rect2 = folder.grow(-MARGIN)
	inner.size.x -= FILE_WIDTH + GAP
	return inner


## The chosen person's sheet in [param folder].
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
