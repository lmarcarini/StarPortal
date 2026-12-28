class_name DeskLayout
extends RefCounted
## Where the Office's folders lie, at 1920 x 1080. [code]desk[/code] is where the folders open,
## clear of the Ring overlay's alerts and Ring; a folder starts [constant FOLDER_INSET] under its
## top, clear of the call plate too. It has the dividers ([code]tabs[/code])
## down the right edge beside it. A wider window widens the desk and moves the dividers right. The
## things on the bare desk stand where the 3D scene puts them ([OfficeDesk3D]).
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Regions at the design width, as x, y, w, h (docs/reference/layout.json desk_*).
const REGIONS: Dictionary[StringName, Rect2] = {
	&"desk": Rect2(360, 104, 1424, 804),
	&"book": Rect2(360, 104, 1424, 804),
	&"tabs": Rect2(1764, 170, 156, 716),
}
## The highest a name over a thing of the desk may stand, clear of the readings.
const NAMES_TOP: float = 78.0
## The key back to the desk, relative to the desk: top left on every folder, book and board.
const KEY: Rect2 = Rect2(36, 8, 110, 46)
## Where the tabs beside that key start, relative to the desk.
const TABS_X: float = 156.0
## Where they end at the latest, clear of the call plate.
const TABS_END: float = 1228.0
## How far a folder that fills the desk sits from the desk's edges (left and right, top).
const FOLDER_INSET: Vector2 = Vector2(20, 66)
## Regions that move right with the extra width.
const RIGHT: Array[StringName] = [&"tabs"]
## Where a book, folder or dossier of a set size lies: the desk, centred when it is wider.
const BOOK: StringName = &"book"
## Regions that stay about the middle of the window, over the Ring.
const CENTRED: Array[StringName] = [BOOK]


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
