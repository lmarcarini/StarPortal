class_name BreakerProp
extends LedgeProp
## The Close breaker on the portal ledge (replaces CLOSE): a steel box stencilled HORIZON
## CUT-OFF, a red T-handle standing out of it and a hazard-striped flip cover over the handle's
## slot. Closed, the cover is down; armed, it is up and the handle shows whole, its red lamp
## blinking. Pulling it shuts the wormhole.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal ledge)

## The prop's size.
const PROP_SIZE: Vector2 = Vector2(200, 270)

const _RED: Color = Color("#b3261c")
const _RED_DARK: Color = Color("#6e140e")
const _BOX: Rect2 = Rect2(14, 120, 172, 146)

## True while the cover is up, waiting for the pull.
var armed: bool = false


func _ready() -> void:
	custom_minimum_size = PROP_SIZE
	size = PROP_SIZE


func _outline() -> PackedVector2Array:
	return RefPaint.rounded(Rect2(10, 20, 180, 248), 10.0)


func _paint_prop() -> void:
	_paint_handle()
	RefPaint.steel_plate(self, _BOX, true, true)
	var stencil: Color = RefPaint.HAZARD_YELLOW
	draw_string(
		RefText.LABEL,
		Vector2(_BOX.position.x, 152),
		"HORIZON CUT-OFF",
		HORIZONTAL_ALIGNMENT_CENTER,
		_BOX.size.x,
		22,
		stencil
	)
	var lamp: Vector2 = Vector2(100, 246)
	if can_act() and (not armed or fmod(get_time() * 2.0, 1.0) < 0.6):
		RefPaint.lamp_on(self, lamp, 7.0, Color("#ff4a36"))
	else:
		RefPaint.lamp_off(self, lamp, 7.0, false)
	var cover: Rect2 = Rect2(34, 166, 132, 60)
	if armed:
		cover = Rect2(34, 88, 132, 24)
	RefHazard.face(self, cover)


func _paint_handle() -> void:
	var rise: float = 0.0 if armed else 30.0
	var stem: Rect2 = Rect2(88, 52 + rise, 24, 120)
	RefPaint.gradient(self, stem, 4.0, [Color("#8b8f92"), Color("#4b4e51")])
	var bar: Rect2 = Rect2(36, 26 + rise, 128, 34)
	draw_polygon(RefPaint.rounded(bar.grow(2.0), 12.0), [_RED_DARK])
	RefPaint.gradient(self, bar, 11.0, [_RED, _RED_DARK])
	draw_line(
		bar.position + Vector2(14, 6),
		Vector2(bar.end.x - 14, bar.position.y + 6),
		Color(1, 1, 1, 0.35),
		3.0
	)
