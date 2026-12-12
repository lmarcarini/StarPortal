class_name CommunicatorProp
extends LedgeProp
## The communicator on the portal ledge (replaces HAIL and HAIL TEAM): a chunky field
## walkie-talkie standing in its charging dock. A rubber antenna, a volume knob and the channel
## knob on top (W for the world, T for a team of ours), a green LED that blinks while someone
## can answer, a small green LCD naming the channel, a speaker grille, the push-to-talk key on
## its side and a strip of label tape. Before the team channel upgrade the T is taped over.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal ledge)

## The prop's size, standing in its dock.
const PROP_SIZE: Vector2 = Vector2(170, 350)

const _RUBBER: Color = Color("#1b1d1c")
const _RUBBER_LIGHT: Color = Color("#2e312f")
const _OLIVE_TOP: Color = Color("#5d6648")
const _OLIVE_BOTTOM: Color = Color("#383e2c")
const _OLIVE_EDGE: Color = Color("#22261b")
const _SLOT: Color = Color("#20241a")
const _BODY: Rect2 = Rect2(12, 112, 146, 196)

## True when the knob is on T (a team of ours), else on W (the world).
var team_channel: bool = false
## False until the team channel upgrade: the T is taped over.
var team_fitted: bool = true


func _ready() -> void:
	custom_minimum_size = PROP_SIZE
	size = PROP_SIZE


func _outline() -> PackedVector2Array:
	return RefPaint.rounded(Rect2(2, 0, 166, PROP_SIZE.y), 18.0)


func _paint_prop() -> void:
	_paint_dock()
	_paint_antenna()
	_paint_body()
	_paint_knobs()
	_paint_face()


func _paint_dock() -> void:
	var dock: Rect2 = Rect2(0, 296, 170, 54)
	RefPaint.gradient(self, dock, 8.0, [Color("#3a3d40"), Color("#1d1f21")])
	draw_line(Vector2(10, 300), Vector2(160, 300), Color(1, 1, 1, 0.18), 2.0)
	RefPaint.lamp_on(self, Vector2(148, 326), 4.0, UiThemeHardware.AMBER)
	draw_string(
		RefText.LABEL,
		Vector2(16, 333),
		"CHG",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		Color(1, 1, 1, 0.4)
	)


func _paint_antenna() -> void:
	var stub: Rect2 = Rect2(34, 10, 18, 104)
	draw_polygon(RefPaint.rounded(stub, 9.0), [_RUBBER])
	for y: float in range(26, 108, 9):
		draw_line(Vector2(36, y), Vector2(50, y), _RUBBER_LIGHT, 2.0)
	draw_circle(Vector2(43, 11), 9.0, _RUBBER)
	draw_circle(Vector2(40, 8), 3.0, Color(1, 1, 1, 0.12))


func _paint_body() -> void:
	draw_polygon(RefPaint.rounded(_BODY.grow(2.0), 22.0), [_OLIVE_EDGE])
	RefPaint.gradient(self, _BODY, 20.0, [_OLIVE_TOP, _OLIVE_BOTTOM])
	draw_line(Vector2(34, 115), Vector2(136, 115), Color(1, 1, 1, 0.22), 2.0)
	draw_polygon(RefPaint.rounded(Rect2(12, 150, 12, 124), 4.0), [_RUBBER])
	var ptt: Rect2 = Rect2(2, 164, 12, 60)
	draw_polygon(RefPaint.rounded(ptt, 4.0), [_RUBBER_LIGHT])
	for y: float in range(172, 220, 8):
		draw_line(Vector2(4, y), Vector2(12, y), _RUBBER, 2.0)


func _paint_knobs() -> void:
	_knob(Vector2(84, 104), 13.0, -90.0)
	var angle: float = -40.0 if team_channel else -140.0
	_knob(Vector2(124, 98), 19.0, angle)
	var ink: Color = Color(1, 1, 1, 0.75)
	draw_string(RefText.LABEL, Vector2(97, 82), "W", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)
	if team_fitted:
		draw_string(RefText.LABEL, Vector2(143, 82), "T", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, ink)
	else:
		draw_rect(Rect2(139, 70, 16, 14), UiThemeHardware.PAPER.darkened(0.15))


func _knob(centre: Vector2, radius: float, pointer_deg: float) -> void:
	draw_circle(centre + Vector2(0, 3), radius, Color(0, 0, 0, 0.45))
	draw_circle(centre, radius, Color("#26282a"))
	for i: int in 18:
		var a: float = TAU * float(i) / 18.0
		var dir: Vector2 = Vector2.from_angle(a)
		draw_line(centre + dir * (radius - 4.0), centre + dir * radius, Color("#4a4d50"), 2.0)
	draw_circle(centre, radius - 6.0, Color("#323538"))
	var tip: Vector2 = centre + Vector2.from_angle(deg_to_rad(pointer_deg)) * (radius - 3.0)
	draw_line(centre, tip, Color(1, 1, 1, 0.85), 3.0, true)


func _paint_face() -> void:
	var on: bool = can_act() and fmod(get_time() * 1.4, 1.0) < 0.55
	if on:
		RefPaint.lamp_on(self, Vector2(140, 134), 5.0, UiThemeHardware.CRT_GREEN)
	else:
		RefPaint.lamp_off(self, Vector2(140, 134), 5.0, true)
	var lcd: Rect2 = Rect2(32, 140, 96, 34)
	draw_polygon(RefPaint.rounded(lcd.grow(3.0), 5.0), [_OLIVE_EDGE])
	draw_polygon(RefPaint.rounded(lcd, 3.0), [UiThemeHardware.CRT_GLASS])
	var channel: String = "CH  TEAM" if team_channel else "CH  WORLD"
	var green: Color = UiThemeHardware.CRT_GREEN
	if not can_act():
		green.a = 0.35
	draw_string(
		RefText.MONO_BOLD, Vector2(40, 164), channel, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, green
	)
	for y: float in range(190, 270, 11):
		draw_line(Vector2(38, y), Vector2(132, y), _SLOT, 6.0, true)
		draw_line(Vector2(38, y + 3), Vector2(132, y + 3), Color(1, 1, 1, 0.06), 1.0)
	var tape: Rect2 = Rect2(36, 278, 98, 20)
	draw_rect(tape, UiThemeHardware.PAPER)
	draw_string(
		RefText.LABEL,
		Vector2(44, 294),
		"BASE COMMS",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		15,
		UiThemeHardware.INK
	)
