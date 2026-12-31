class_name StaffPortrait
extends TextureRect
## A staff member's portrait (docs/content/portraits.md, "Sizes"): the photograph of the 3D person
## ([PortraitStudio]), or with 3D people off the drawing, shown only at whole-number scales with
## nearest filtering. [member crop] shows a square window of the portrait (the face on a 48 px list
## row) instead of the whole of it. Until a photograph is taken its empty ground shows.
## Bible: docs/content/portraits.md

## The longest side, in pixels, that the small photograph is sharp enough for.
const SMALL: float = 100.0
## The face window of the portrait: 48 px square from the hairline to the chin.
const FACE := Rect2i(23, 15, 48, 48)
## Rows of the whole head, hair to collar, and its middle column (head_window()).
const HEAD_ROWS := Vector2i(6, 68)
const HEAD_X: int = 47

## Whole-number scale (1 = 96 px).
var portrait_scale: int = 1:
	set = set_portrait_scale
## The part of the portrait shown; empty for the whole portrait.
var crop: Rect2i = Rect2i():
	set = set_crop

var _id: StringName = &""
var _record: Dictionary = {}


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_resize()
	PeopleStyle.follow(self)
	set_process(false)


## Shows the portrait of [param id] drawn from [param record] (from the cache); an empty
## record clears it.
func show_record(id: StringName, record: Dictionary) -> void:
	_id = id
	_record = record
	set_process(false)
	if record.is_empty():
		texture = null
		return
	if PeopleStyle.has_photograph(record):
		_show_photograph()
	else:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		texture = _cropped(PortraitCache.texture_for(id, record))
	_resize()


## Follows [PeopleStyle]: the photograph, or the drawn portrait.
func use_body(_on: bool) -> void:
	var given: Vector2 = size
	show_record(_id, _record)
	size = given


## Shows the photograph, or its empty ground until it is taken. Only a portrait that is on the
## screen asks for one.
func _show_photograph() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var picture: ImageTexture = _photograph()
	set_process(picture == null)
	texture = _cropped(picture if picture != null else PortraitStudio.blank())


# Waits for the photograph.
func _process(_delta: float) -> void:
	if _photograph() != null:
		_show_photograph()


func _photograph() -> ImageTexture:
	if not is_visible_in_tree():
		return null
	var is_small: bool = maxf(side(), size.x) <= SMALL
	return PortraitStudio.picture_of(
		_record, PortraitStudio.Kind.SMALL if is_small else PortraitStudio.Kind.WHOLE
	)


## The part of [param full] in [member crop], which counts in the drawn portrait's pixels.
func _cropped(full: Texture2D) -> Texture2D:
	if not crop.has_area():
		return full
	var window := AtlasTexture.new()
	window.atlas = full
	window.region = StaffPortrait.on_texture(Rect2(crop), full)
	return window


## Where [param window], in the drawn portrait's pixels, is on [param full], whatever its size.
static func on_texture(window: Rect2, full: Texture2D) -> Rect2:
	var ratio: float = full.get_width() / float(PortraitPainter.SIZE)
	return Rect2(window.position * ratio, window.size * ratio)


## The id shown, or &"".
func get_id() -> StringName:
	return _id


## The part of the portrait that shows the whole head in a space of [param size], in the same
## proportions, so the face is never stretched.
static func head_window(size: Vector2) -> Rect2:
	var high: float = HEAD_ROWS.y - HEAD_ROWS.x
	var wide: float = minf(high * size.x / maxf(size.y, 1.0), PortraitPainter.SIZE - 2.0)
	return Rect2(HEAD_X - wide * 0.5, HEAD_ROWS.x, wide, high)


## Sets the scale; values below 1 become 1.
func set_portrait_scale(value: int) -> void:
	portrait_scale = maxi(1, value)
	_resize()


## Sets the crop window.
func set_crop(value: Rect2i) -> void:
	crop = value
	_resize()


## The side of the control in pixels: the shown part times [member portrait_scale].
func side() -> int:
	var base: int = crop.size.x if crop.has_area() else PortraitPainter.SIZE
	return base * portrait_scale


func _resize() -> void:
	var length: float = side()
	custom_minimum_size = Vector2(length, length)
	size = custom_minimum_size
