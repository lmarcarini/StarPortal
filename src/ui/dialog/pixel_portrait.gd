class_name PixelPortrait
extends PortraitRenderer
## A speaker drawn as a pixel-art portrait, the same art as the staff (docs/content/portraits.md):
## the appearance record is rolled from the PortraitDef's "seed" and "field" (and "sex",
## "age", "variant" when given), painted once by PortraitPainter and shown at the largest
## whole-number scale that fits, on a dark backdrop lit with the mood's tint. Idle: a one-pixel
## breath. Replaces the placeholder figure for human speakers (owner fix 2026-11-28).
## Bible: docs/content/dialogue-screen.md section 3; docs/content/portraits.md

## Seconds of one breath.
const BREATH_SECONDS: float = 4.0
## Per mood: the backdrop's tint.
const LIGHT: Dictionary[StringName, Color] = {
	&"neutral": Color(0.55, 0.5, 0.35),
	&"pleased": Color(0.7, 0.55, 0.3),
	&"wary": Color(0.35, 0.45, 0.6),
	&"angry": Color(0.7, 0.25, 0.2),
}

var _texture: ImageTexture = null
var _time: float = 0.0


## The appearance record [param portrait] stands for: rolled from its "seed" and "field",
## with its "sex", "age" and "variant" laid over when given.
static func record_of(portrait: PortraitDef) -> Dictionary:
	var params: Dictionary = portrait.params
	var record: Dictionary = AppearanceRules.roll_seeded(
		str(params.get("seed", portrait.id)),
		str(params.get("field", AppearanceRules.DEFAULT_FIELD)),
		str(params.get("sex", ""))
	)
	for key: String in ["age", "variant"]:
		if params.has(key):
			record[key] = str(params[key])
	return record


## Paints the portrait of [param portrait].
func setup(portrait: PortraitDef) -> void:
	super.setup(portrait)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_texture = PortraitCache.texture_for(
		StringName("speaker_" + String(portrait.id)), record_of(portrait)
	)


## Shows the staff portrait of [param id] drawn from [param record] (a person's appearance)
## instead of the one rolled from the definition: a team leader on the link looks as they do
## in the Personnel office and on the face tiles.
func show_record(id: StringName, record: Dictionary) -> void:
	if not record.is_empty():
		_texture = PortraitCache.texture_for(id, record)
		queue_redraw()


## The portrait texture drawn.
func get_texture() -> Texture2D:
	return _texture


func _process(delta: float) -> void:
	advance(delta)


## Moves the animation on by [param delta] seconds (tests call it directly).
func advance(delta: float) -> void:
	if animated:
		_time += delta
		queue_redraw()


## The whole-number scale the portrait is drawn at in [param area].
static func scale_for(area: Vector2) -> int:
	return maxi(1, floori(minf(area.x, area.y) / PortraitPainter.SIZE))


## The portrait's rectangle in this renderer, breath included.
func portrait_rect() -> Rect2:
	var side: float = PortraitPainter.SIZE * scale_for(size)
	var breath: float = 0.0
	if animated and sin(_time * TAU / BREATH_SECONDS) > 0.0:
		breath = scale_for(size)
	return Rect2(Vector2((size.x - side) * 0.5, size.y - side + breath), Vector2(side, side))


func _draw() -> void:
	if def == null or _texture == null or size.x <= 0.0:
		return
	var tint: Color = LIGHT.get(mood, LIGHT[&"neutral"])
	draw_rect(Rect2(Vector2.ZERO, size), tint.darkened(0.85))
	draw_circle(
		Vector2(size.x * 0.5, size.y * 0.45), minf(size.x, size.y) * 0.42, tint.darkened(0.6)
	)
	draw_texture_rect(_texture, portrait_rect(), false)
