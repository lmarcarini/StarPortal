class_name StationClamp
extends RefKey
## One station's key. On the Ring overlay it is a bronze disc on the Ring with the station's
## symbol, lit while the player is at that station; its name shows over it only while it is
## pointed at or has focus. Elsewhere it is the bottom bar's key.
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)

## True while the key is a disc on the Ring.
var on_ring: bool = false:
	set(value):
		on_ring = value
		if _card != null:
			_card.is_quiet = value
		queue_redraw()
## Which station it is, left to right.
var place: int = 0


## Gives the key its help line, shown everywhere but on the Ring (there the name shows).
func set_help(text_key: String) -> void:
	super(text_key)
	_card.is_quiet = on_ring


func _draw() -> void:
	if not on_ring:
		super()
		return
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
