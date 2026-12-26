class_name RoomCardKey
extends Button
## One room of the Base's Build tray (interface-reference.md sections 8 and 11): a small model of
## the room itself (tools/room_models), its name and its price, with no plate; the picked one
## glows amber; one that can't be built now is dim with the reason on its hover card.
## Bible: docs/content/interface-reference.md sections 8 and 11

## Card size, in pixels.
const SIZE: Vector2 = Vector2(114, 158)
## The picture of a room's model, by def id.
const MODEL: String = "res://art/ui/rooms/%s.png"
## Title size, in pixels.
const TITLE: int = 20
## Smallest title size, in pixels, before the text is left as it is.
const MIN_TITLE: int = 14

var def_id: StringName = &""
var title: String = ""
var price: String = ""
var cells: String = ""

var _card: HoverCard = null
var _model: Texture2D = null


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	toggle_mode = true
	custom_minimum_size = SIZE
	RefKeyLook.clear_boxes(self)
	clip_text = true
	add_theme_color_override(&"font_disabled_color", Color(0, 0, 0, 0))
	for state: StringName in [&"font_pressed_color", &"font_hover_color", &"font_focus_color"]:
		add_theme_color_override(state, Color(0, 0, 0, 0))
	add_theme_color_override(&"font_hover_pressed_color", Color(0, 0, 0, 0))
	add_theme_color_override(&"font_color", Color(0, 0, 0, 0))
	for event: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		event.connect(queue_redraw)
	toggled.connect(queue_redraw.unbind(1))


## Sets the hover card to [param help] (translated text or a key).
func set_help(help: String) -> void:
	if _card == null:
		_card = HoverCard.attach(self, help)
	elif help != "":
		_card.set_text(help)


func _draw() -> void:
	var lit: bool = button_pressed
	var hot: bool = is_hovered() and not disabled
	var picture: Rect2 = Rect2(4, 0, size.x - 8.0, (size.x - 8.0) * 0.75)
	if lit:
		for i: int in 6:
			var r: float = 30.0 + i * 5.0
			draw_circle(picture.get_center(), r, Color(RefPaint.AMBER, 0.07))
	_draw_model(picture, lit or hot)
	var ink: Color = RefPaint.TEXT
	if disabled:
		ink = RefPaint.INK_OF[RefPaint.KeyStyle.OFF]
	elif lit or hot:
		ink = RefPaint.AMBER_HI
	var lines: PackedStringArray = title_lines(title, size.x)
	var y: float = picture.end.y + 12.0
	for line: String in lines:
		fitted(line, size.x, ink).draw_soft(self, Vector2(size.x * 0.5, y), line, "mm")
		y += 18.0
	var under: Color = Color8(205, 192, 160) if not disabled else ink
	var small: RefText = RefText.make(RefText.LABEL_MEDIUM, 18, under)
	small.draw_soft(self, Vector2(size.x * 0.5, y + 1.0), price, "mm")
	if has_focus(true):
		RefPaint.outline(self, Rect2(Vector2.ZERO, size), RefPaint.AMBER_HI, 2.0)


## The room's small model, or its icon on a disc for what is no room (the doors).
func _draw_model(picture: Rect2, bright: bool) -> void:
	var path: String = MODEL % def_id
	if _model == null and ResourceLoader.exists(path):
		_model = load(path)
	if _model == null:
		var centre: Vector2 = picture.get_center()
		RingPaint.disc(self, centre, 29.0, button_pressed)
		RefIcons.draw(
			self, &"plus", Rect2(centre - Vector2(14, 14), Vector2(28, 28)), RefPaint.TEXT
		)
		return
	var tint: Color = Color(1.12, 1.1, 1.05) if bright else Color.WHITE
	if disabled:
		tint = Color(0.42, 0.42, 0.42, 0.8)
	draw_texture_rect(_model, picture, false, tint)


## Splits [param text] into one line, or two balanced at a space when it is wider than
## [param room] at the title size (owner request 2026-11-27: long names were cut).
static func title_lines(text: String, room: float) -> PackedStringArray:
	var face: RefText = RefText.make(RefText.LABEL, TITLE, Color.WHITE)
	if face.width(text) <= room or not " " in text:
		return PackedStringArray([text])
	var best: PackedStringArray = PackedStringArray([text])
	var best_width: float = INF
	var words: PackedStringArray = text.split(" ")
	for cut: int in range(1, words.size()):
		var first: String = " ".join(words.slice(0, cut))
		var second: String = " ".join(words.slice(cut))
		var widest: float = maxf(face.width(first), face.width(second))
		if widest < best_width:
			best_width = widest
			best = PackedStringArray([first, second])
	return best


## The title face for [param line], shrunk until it fits [param room] (down to
## [constant MIN_TITLE]).
static func fitted(line: String, room: float, ink: Color) -> RefText:
	var px: int = TITLE
	var face: RefText = RefText.make(RefText.LABEL, px, ink)
	while px > MIN_TITLE and face.width(line) > room:
		px -= 1
		face = RefText.make(RefText.LABEL, px, ink)
	return face
