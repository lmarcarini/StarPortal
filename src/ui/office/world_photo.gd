class_name WorldPhoto
extends Control
## One recently changed world among the photographs on the desk: a print of the Drone's picture
## with the world's name (its address code while it has none) written under it, a round sticker
## in its threat level's colour, and a yellow slip with the money its findings would bring if
## reported now. A picture laid on the 3D desk.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Size it is laid out at.
const SIZE: Vector2 = Vector2(280, 250)
## The print's white edge, and the strip under the picture for the name.
const EDGE: float = 14.0
const STRIP: float = 54.0
const _WHITE: Color = Color8(244, 242, 234)
const _YELLOW: Color = Color8(246, 222, 98)

## The world shown.
var world_id: StringName = &""

var _thumb := WorldThumb.new()
var _slip := Control.new()
var _title: String = ""
var _sticker: Color = FieldReportRules.UNCLASSIFIED
var _slip_k: int = 0


func _init() -> void:
	_thumb.custom_minimum_size = Vector2.ZERO
	add_child(_thumb)
	_slip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slip.draw.connect(_draw_slip)
	add_child(_slip)
	resized.connect(_layout)


func _ready() -> void:
	_layout()


## Shows [param world] of [param state].
func show_world(state: GameState, world: StringName) -> void:
	if world != world_id or not _thumb.has_picture():
		_thumb.show_world(world)
	world_id = world
	_title = state.worlds.name_of(world)
	if _title.is_empty():
		_title = AddressCode.of_world(world, state)
	_sticker = FieldReportRules.class_color(state, world)
	_slip_k = FieldReportRules.unreported_k(state, world)
	queue_redraw()
	_slip.queue_redraw()


## The money on the slip, in $k (0: no slip).
func get_slip_k() -> int:
	return _slip_k


## The sticker's colour.
func get_sticker() -> Color:
	return _sticker


## Whether the Drone's picture is on the print.
func has_picture() -> bool:
	return _thumb.has_picture()


func _layout() -> void:
	_thumb.position = Vector2(EDGE, EDGE)
	_thumb.size = size - Vector2(EDGE * 2.0, EDGE + STRIP)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _WHITE)
	var y: float = size.y - STRIP * 0.5 + 1.0
	draw_circle(Vector2(size.x - EDGE - 11.0, y), 11.0, _sticker, true, -1.0, true)
	draw_arc(Vector2(size.x - EDGE - 11.0, y), 11.0, 0, TAU, 32, Color(0, 0, 0, 0.35), 1.5, true)
	var style: RefText = RefText.make(RefText.LABEL, 27, DeskPaint.INK)
	var room: float = size.x - EDGE * 2.0 - 32.0
	style = RefFit.shrunk(style, _title, room, 19)
	style.draw(self, Vector2(EDGE + 2.0, y), RefFit.clipped(style, _title, room), "lm")


## Drawn over the picture.
func _draw_slip() -> void:
	if _slip_k <= 0:
		return
	var words: String = "+" + MoneyLabel.format_k(_slip_k)
	var style: RefText = RefText.make(RefText.MONO_BOLD, 24, DeskPaint.INK)
	var half := Vector2(style.width(words) * 0.5 + 14.0, 21.0)
	_slip.draw_set_transform(Vector2(size.x - half.x - 8.0, 36.0), deg_to_rad(4.0))
	DeskPaint.sheet(_slip, Rect2(-half, half * 2.0), _YELLOW)
	style.draw(_slip, Vector2(0, 1), words, "mm")
	_slip.draw_set_transform(Vector2.ZERO)
