class_name StationClamp
extends RefKey
## One station's key. On the Ring overlay it is a clamp of the Ring: the lens lights while the
## player is at that station, and its name stands beside it. Elsewhere it is the bottom bar's
## key.
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)

## True while the key is a clamp on the Ring.
var on_ring: bool = false:
	set(value):
		on_ring = value
		queue_redraw()
## Which clamp it is, left to right.
var place: int = 0


func _draw() -> void:
	if not on_ring:
		super()
		return
	var origin: Vector2 = RingLayout.CLAMPS[place].position
	var lens: Vector2 = RingLayout.LENSES[place] - origin
	var lit: bool = style == RefPaint.KeyStyle.AMBER and not disabled
	if alarm:
		RingPaint.glow(self, lens, 22.0, RefPaint.RED)
		draw_circle(lens, 13.0, RefPaint.RED, true, -1.0, true)
	elif lit:
		RingPaint.lens(self, lens, 17.0)
	elif is_hovered() and not disabled:
		RingPaint.glow(self, lens, 15.0, RefPaint.AMBER)
	var ink: Color = Color8(226, 216, 190)
	if disabled:
		ink = Color8(128, 122, 108)
	elif alarm:
		ink = Color8(255, 128, 108)
	elif lit or is_hovered():
		ink = RefPaint.AMBER_HI
	var face: RefText = RefText.make(RefText.LABEL, 32 if lit else 27, ink, 1.0)
	var at: Vector2 = RingLayout.LABELS[place] - origin
	face.draw_soft(self, at, tr(label).capitalize(), RingLayout.LABEL_ANCHORS[place])
	if has_focus(true):
		draw_arc(lens, 25.0, 0.0, TAU, 40, RefPaint.AMBER_HI, 2.5, true)
