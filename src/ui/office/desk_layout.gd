class_name DeskLayout
extends RefCounted
## Where the Office desk's objects sit, at 1920 x 1080 (owner, 2026-12-16; mock-up
## office-desk.png). The desk fills the station area; the filing cabinet stands in the right
## panel's slot. A wider window widens the desk and moves the cabinet right, like the frame.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Regions at the design width, as x, y, w, h.
const REGIONS: Dictionary[StringName, Rect2] = {
	&"desk": Rect2(400, 84, 1124, 780),
	&"rail": Rect2(432, 96, 1060, 290),
	&"ledger": Rect2(432, 454, 252, 380),
	&"reports": Rect2(712, 410, 450, 420),
	&"files": Rect2(1176, 430, 340, 424),
	&"cabinet": Rect2(1536, 92, 368, 772),
}
## The key back to the desk, relative to the desk: top left on every folder, book and board.
const KEY: Rect2 = Rect2(20, 8, 122, 46)
## Where the tabs beside that key start, relative to the desk.
const TABS_X: float = 156.0
## How far a folder that fills the desk sits from the desk's edges (left and right, top).
const FOLDER_INSET: Vector2 = Vector2(20, 66)
## Regions that move right with the extra width.
const RIGHT: Array[StringName] = [&"cabinet"]


## Region [param id] for a window [param width] wide.
static func region(id: StringName, width: float) -> Rect2:
	var rect: Rect2 = REGIONS[id]
	var extra: float = maxf(0.0, width - FrameLayout.WIDTH)
	if RIGHT.has(id):
		rect.position.x += extra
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
