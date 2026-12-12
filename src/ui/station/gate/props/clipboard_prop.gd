class_name ClipboardProp
extends LedgeProp
## The mission clipboard on the portal ledge (replaces TEAM): a hardboard clipboard leaning on a
## stand, a steel clip at the top holding the team sheet: MISSION and the world's name, four
## photo boxes (the planned team's faces when there is one) and ruled lines, with a red
## TEAM stamp. Picking it up opens the full mission sheet on the right.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal ledge)

## The prop's size, leaning on its stand.
const PROP_SIZE: Vector2 = Vector2(230, 300)

const _BOARD: Color = Color("#7b5a3a")
const _BOARD_DARK: Color = Color("#4f3824")
const _STEEL: Color = Color("#a7abad")
const _STAMP: Color = Color("#b8382c")
const _SHEET: Rect2 = Rect2(30, 56, 170, 214)

## The world named on the sheet.
var world_name: String = ""
## The planned team's portraits (null for an empty box), at most four.
var faces: Array[Texture2D] = []


func _ready() -> void:
	custom_minimum_size = PROP_SIZE
	size = PROP_SIZE


func _outline() -> PackedVector2Array:
	return RefPaint.rounded(Rect2(12, 18, 206, 274), 10.0)


func _paint_prop() -> void:
	draw_polygon(RefPaint.rounded(Rect2(18, 24, 200, 272), 10.0), [Color(0, 0, 0, 0.45)])
	var board: Rect2 = Rect2(12, 18, 206, 274)
	RefPaint.gradient(self, board, 10.0, [_BOARD, _BOARD_DARK])
	draw_line(Vector2(22, 21), Vector2(208, 21), Color(1, 1, 1, 0.18), 2.0)
	RefPaint.paper(self, _SHEET, Color(0, 0, 0, 0))
	_paint_sheet()
	_paint_clip()


func _paint_sheet() -> void:
	var ink: Color = UiThemeHardware.INK
	draw_string(RefText.LABEL, Vector2(42, 86), "MISSION", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
	draw_string(
		RefText.LABEL_MEDIUM,
		Vector2(42, 106),
		world_name.to_upper(),
		HORIZONTAL_ALIGNMENT_LEFT,
		150,
		16,
		ink.lightened(0.25)
	)
	for i: int in 4:
		var box: Rect2 = Rect2(42 + i * 38, 118, 32, 38)
		var face: Texture2D = faces[i] if i < faces.size() else null
		if face != null:
			draw_texture_rect(face, box, false)
		else:
			draw_rect(box, Color(ink, 0.08))
		draw_rect(box, Color(ink, 0.5), false, 1.5)
	for y: float in range(176, 258, 14):
		draw_line(Vector2(42, y), Vector2(188, y), Color(ink, 0.22), 1.5)
	draw_set_transform(Vector2(120, 236), deg_to_rad(-8.0))
	var stamp: Rect2 = Rect2(0, 0, 66, 26)
	draw_rect(stamp, Color(_STAMP, 0.85), false, 2.5)
	draw_string(
		RefText.LABEL,
		Vector2(9, 20),
		"TEAM",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		20,
		Color(_STAMP, 0.85)
	)
	draw_set_transform(Vector2(0, -_lift_offset()))


func _paint_clip() -> void:
	var clip: Rect2 = Rect2(70, 30, 90, 34)
	draw_polygon(RefPaint.rounded(clip.grow(2.0), 8.0), [Color("#55595c")])
	RefPaint.gradient(self, clip, 7.0, [_STEEL, Color("#6c7073")])
	draw_line(Vector2(80, 36), Vector2(150, 36), Color(1, 1, 1, 0.5), 2.0)
	draw_circle(Vector2(84, 54), 4.0, Color("#3d4043"))
	draw_circle(Vector2(146, 54), 4.0, Color("#3d4043"))
	draw_arc(Vector2(115, 30), 16.0, PI, TAU, 16, Color("#6c7073"), 5.0, true)
