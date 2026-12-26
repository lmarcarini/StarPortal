class_name DeskLayout
extends RefCounted
## Where the Office desk's objects sit, at 1920 x 1080 (owner, 2026-12-16; mock-up
## office-desk.png). The wood fills the window (owner, 2026-12-25: no bars); [code]desk[/code] is
## where the folders open, clear of the Ring overlay's alerts, call plate and Ring. A wider window
## widens the desk, moves the cabinet right and keeps the reports, files and rail centred.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Regions at the design width, as x, y, w, h (docs/reference/layout.json desk_*).
const REGIONS: Dictionary[StringName, Rect2] = {
	&"desk": Rect2(400, 84, 1124, 824),
	&"book": Rect2(400, 84, 1124, 824),
	&"rail": Rect2(456, 96, 1060, 290),
	&"ledger": Rect2(84, 640, 252, 380),
	&"reports": Rect2(500, 440, 450, 420),
	&"files": Rect2(1090, 456, 340, 424),
	&"cabinet": Rect2(1536, 184, 368, 772),
}
## The key back to the desk, relative to the desk: top left on every folder, book and board.
const KEY: Rect2 = Rect2(20, 8, 122, 46)
## Where the tabs beside that key start, relative to the desk.
const TABS_X: float = 156.0
## How far a folder that fills the desk sits from the desk's edges (left and right, top).
const FOLDER_INSET: Vector2 = Vector2(20, 66)
## Regions that move right with the extra width.
const RIGHT: Array[StringName] = [&"cabinet"]
## Where a book, folder or dossier of a set size lies: the desk, centred when it is wider.
const BOOK: StringName = &"book"
## Regions that stay about the middle of the window, over the Ring.
const CENTRED: Array[StringName] = [&"rail", &"reports", &"files", BOOK]


## Region [param id] for a window [param width] wide.
static func region(id: StringName, width: float) -> Rect2:
	var rect: Rect2 = REGIONS[id]
	var extra: float = maxf(0.0, width - RingLayout.WIDTH)
	if RIGHT.has(id):
		rect.position.x += extra
	elif CENTRED.has(id):
		rect.position.x += roundf(extra * 0.5)
	elif id == &"desk":
		rect.size.x += extra
	return rect


## Puts [param control] over [param rect]. Set through its offsets, so a control whose
## wrapped text once needed more height comes back to the rect when it no longer does.
static func place(control: Control, rect: Rect2) -> void:
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y
