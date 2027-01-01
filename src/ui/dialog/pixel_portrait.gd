class_name PixelPortrait
extends PortraitRenderer
## A speaker drawn as a pixel-art portrait, the same art as the staff (docs/content/portraits.md):
## the appearance record is rolled from the PortraitDef's "seed" and "field" (and "sex",
## "age", "variant" when given), painted once by PortraitPainter and shown at a whole-number
## scale that fills the whole window (owner fix 2026-12-12: the portrait sat as a small box
## inside the call and report windows): the largest that fits when it fills at least
## [constant FIT_SHARE] of the window, its edge pixels stretched into the thin margin left;
## otherwise the smallest that covers it, cropped from the sides and the bottom but never
## through the top of the head. A faint wash of the mood's tint lies over it. Idle: a
## one-pixel breath. Other peoples (kind &"alien") are drawn and shown alike. A &"picture"
## kind shows its file instead, a pixel-art square of the same size (PortraitPainter.SIZE).
## With 3D people on (PeopleStyle), a human is the photograph of their 3D figure instead, in the
## same place and size, on a layer of its own so that the place behind keeps its hard pixels.
## Once [method come_alive] was called that figure is filmed instead ([LivePortrait]): it breathes,
## blinks, wears the mood on its face and speaks with the voice.
## Replaces the placeholder figure for human speakers (owner fix 2026-11-28).
## Bible: docs/content/dialogue-screen.md section 3; docs/content/portraits.md

## Most portrait pixels cropped from the top when the portrait is taller than the window (the
## hair starts lower than this).
const TOP_CROP: int = 6
## The fitting scale is used when the portrait then fills at least this share of the window.
const FIT_SHARE: float = 0.8
## Strength of the mood's wash over the portrait.
const WASH: float = 0.12
## Seconds of one breath.
const BREATH_SECONDS: float = 4.0
## Puts a cut-out photograph against the light, as PortraitShadow does a drawing.
const SHADOW: Shader = preload("res://src/ui/dialog/photo_shadow.gdshader")
## Per mood: the backdrop's tint.
const LIGHT: Dictionary[StringName, Color] = {
	&"neutral": Color(0.55, 0.5, 0.35),
	&"pleased": Color(0.7, 0.55, 0.3),
	&"wary": Color(0.35, 0.45, 0.6),
	&"angry": Color(0.7, 0.25, 0.2),
	&"worried": Color(0.4, 0.45, 0.5),
	&"sad": Color(0.3, 0.38, 0.55),
	&"surprised": Color(0.65, 0.58, 0.4),
	&"pained": Color(0.55, 0.35, 0.3),
}

var _texture: Texture2D = null
var _id: StringName = &""
var _record: Dictionary = {}
var _time: float = 0.0
## The photograph's layer, over the place; null while the portrait is drawn.
var _layer: Control = null
## The person filmed, in the photograph's place as soon as there is a picture; null while the
## portrait is drawn or does not move.
var _live: LivePortrait = null


## The appearance record [param portrait] stands for: rolled from its "seed" and "field",
## with its "sex", "age" and "variant" laid over when given; for another people, rolled from
## its "people", "role" and "seed" (AlienLook).
static func record_of(portrait: PortraitDef) -> Dictionary:
	var params: Dictionary = portrait.params
	if portrait.kind == &"alien":
		return AlienLook.roll(
			str(params.get("people", "")),
			str(params.get("role", "")),
			str(params.get("seed", portrait.id))
		)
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
	if portrait.kind == &"picture":
		_texture = load(str(portrait.params[PortraitDef.PICTURE_PARAM])) as Texture2D
		return
	show_record(StringName("speaker_" + String(portrait.id)), record_of(portrait))


## Shows the staff portrait of [param id] drawn from [param record] (a person's appearance)
## instead of the one rolled from the definition: a team leader on the link looks as they do
## in the Personnel office and on the face tiles.
func show_record(id: StringName, record: Dictionary) -> void:
	if record.is_empty():
		return
	_id = id
	_record = record
	PeopleStyle.follow(self)
	_paint()


## Follows [PeopleStyle]: the photograph, or the drawn portrait.
func use_body(_on: bool) -> void:
	_paint()


## Puts [param place] behind the portrait, in place of its own navy ground.
func set_backdrop(place: Texture2D) -> void:
	super.set_backdrop(place)
	_paint()


## The portrait texture drawn.
func get_texture() -> Texture2D:
	return _live.get_texture() if _is_filmed() else _texture


func come_alive(heard: Callable) -> void:
	super.come_alive(heard)
	_paint()


func set_mood(new_mood: StringName) -> void:
	super.set_mood(new_mood)
	_direct()


func set_animated(on: bool) -> void:
	super.set_animated(on)
	_direct()


## Takes the portrait on its own ground, or cut out when a place stands behind it. A picture
## keeps the ground it was painted on.
func _paint() -> void:
	if _record.is_empty():
		return
	_show_layer(PeopleStyle.has_photograph(_record))
	_show_live(is_alive and _layer != null)
	if _layer != null:
		_texture = PortraitStudio.picture_of(_record, PortraitStudio.Kind.FIGURE, _paint)
	elif backdrop == null and not def.in_shadow:
		_texture = PortraitCache.texture_for(_id, _record)
	else:
		_texture = PortraitCache.figure_for(_id, _record, def.in_shadow)
	queue_redraw()


## Makes or takes away the photograph's layer.
func _show_layer(on: bool) -> void:
	if on == (_layer != null):
		return
	if not on:
		_layer.queue_free()
		_layer = null
		return
	_layer = Control.new()
	_layer.name = "Photograph"
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if def.in_shadow:
		var shadow := ShaderMaterial.new()
		shadow.shader = SHADOW
		_layer.material = shadow
	_layer.draw.connect(_draw_layer)
	add_child(_layer)


## Films [member _record], or stops.
func _show_live(on: bool) -> void:
	if _live != null and (not on or not _live.is_of(_record)):
		_live.queue_free()
		_live = null
	if not on or _live != null:
		return
	_live = LivePortrait.of(_record)
	_live.voice = voice
	_live.came_on.connect(queue_redraw)
	_live.acting.mood = mood
	_live.acting.settle()
	_direct()
	add_child(_live)


## Tells whoever is filmed how to look, and rests the camera while nobody sees them.
func _direct() -> void:
	if _live == null:
		return
	_live.acting.mood = mood
	_live.acting.is_lively = animated
	_live.process_mode = (
		Node.PROCESS_MODE_INHERIT if on_screen and is_inside_tree() else Node.PROCESS_MODE_DISABLED
	)


func _refresh_process() -> void:
	super._refresh_process()
	_direct()


func _is_filmed() -> bool:
	return _live != null and _live.is_on()


func _draw_layer() -> void:
	_draw_person(_layer)
	if not def.in_shadow:
		_draw_wash(_layer)


func _process(delta: float) -> void:
	advance(delta)


## Moves the animation on by [param delta] seconds (tests call it directly).
func advance(delta: float) -> void:
	if animated:
		_time += delta
		queue_redraw()


## The whole-number scale the portrait is drawn at in [param area]: the largest that fits
## when it fills [constant FIT_SHARE] of it, otherwise the smallest that covers it.
static func scale_for(area: Vector2) -> int:
	var longest: float = maxf(area.x, area.y)
	var fit: int = floori(minf(area.x, area.y) / PortraitPainter.SIZE)
	if fit >= 1 and fit * PortraitPainter.SIZE >= longest * FIT_SHARE:
		return fit
	return maxi(1, ceili(longest / PortraitPainter.SIZE))


## The portrait's rectangle in this renderer, breath included: centred across; resting on the
## bottom edge when it fits, else cropped at most [constant TOP_CROP] portrait pixels from the
## top and the rest from the bottom.
func portrait_rect() -> Rect2:
	var scale: int = scale_for(size)
	var side: float = PortraitPainter.SIZE * scale
	var top: float = size.y - side
	if side > size.y:
		top = -minf(floorf((side - size.y) * 0.5), TOP_CROP * scale)
	if animated and not _is_filmed() and sin(_time * TAU / BREATH_SECONDS) > 0.0:
		top += scale
	return Rect2(Vector2(floorf((size.x - side) * 0.5), top), Vector2(side, side))


func _draw() -> void:
	if def == null or size.x <= 0.0 or (_texture == null and _layer == null):
		return
	if backdrop != null:
		draw_backdrop(scale_for(size))
	elif _layer != null:
		draw_texture_rect(PortraitStudio.blank(), Rect2(Vector2.ZERO, size), false)
	if _live != null:
		_live.set_side(portrait_rect().size.x)
	if _layer != null:
		_layer.queue_redraw()
	else:
		_draw_person(self)
		_draw_wash(self)


## Lays the mood's light over all that [param item] shows.
func _draw_wash(item: CanvasItem) -> void:
	var tint: Color = LIGHT.get(mood, LIGHT[&"neutral"])
	item.draw_rect(Rect2(Vector2.ZERO, size), Color(tint, WASH))


## Draws the person, once there is a picture, on [param item].
func _draw_person(item: CanvasItem) -> void:
	var shown: Texture2D = get_texture()
	if shown == null:
		return
	var at: Rect2 = portrait_rect()
	_draw_margins(item, shown, at)
	item.draw_texture_rect(shown, at, false)


## Fills whatever the portrait [param shown] at [param at] leaves uncovered with its own edge pixels
## stretched outward, so the shoulders (and the navy ground, with no place behind) run on to the
## window's edges.
func _draw_margins(item: CanvasItem, shown: Texture2D, at: Rect2) -> void:
	var full: float = shown.get_width()
	var last: float = full - 1.0
	if at.position.x > 0.0:
		var width: float = at.position.x
		item.draw_texture_rect_region(
			shown, Rect2(0.0, at.position.y, width, at.size.y), Rect2(0, 0, 1, full)
		)
		item.draw_texture_rect_region(
			shown,
			Rect2(at.end.x, at.position.y, size.x - at.end.x, at.size.y),
			Rect2(last, 0, 1, full)
		)
	if at.position.y > 0.0:
		item.draw_texture_rect_region(
			shown, Rect2(0.0, 0.0, size.x, at.position.y), Rect2(0, 0, full, 1)
		)
	if at.end.y < size.y:
		item.draw_texture_rect_region(
			shown, Rect2(0.0, at.end.y, size.x, size.y - at.end.y), Rect2(0, last, full, 1)
		)
