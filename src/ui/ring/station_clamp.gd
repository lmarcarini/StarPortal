class_name StationClamp
extends RefKey
## One station's key: a bronze disc on the Ring with the station's symbol, lit while the player
## is at that station; its name shows over it only while it is pointed at or has focus.
## Bible: docs/content/interface-reference.md section 4 (ring_hub)

## Which station it is, left to right.
var place: int = 0


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	var r: float = RingLayout.LENS_R
	var lit: bool = style == RefPaint.KeyStyle.AMBER and not disabled
	var pointed: bool = is_hovered() or has_focus(true)
	if alarm:
		RingPaint.glow(self, centre, r + 6.0, RefPaint.RED)
	RingPaint.disc(self, centre, r, lit and not alarm)
	var side: float = r * 1.04
	var box: Rect2 = Rect2(centre - Vector2(side, side) * 0.5, Vector2(side, side))
	RefIcons.draw(self, icon_id, box, _symbol_ink(lit, pointed))
	if has_focus(true):
		draw_arc(centre, r + 3.0, 0.0, TAU, 40, RefPaint.AMBER_HI, 2.5, true)
	if pointed:
		RingPaint.name_over(self, Vector2(centre.x, centre.y - r - 8.0), tr(label).capitalize())


func _symbol_ink(lit: bool, pointed: bool) -> Color:
	if disabled:
		return Color8(110, 104, 92)
	if alarm:
		return Color8(255, 110, 90)
	if lit:
		return Color8(38, 24, 6)
	return RefPaint.AMBER_HI if pointed else Color8(222, 210, 180)
