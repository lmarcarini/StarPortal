class_name StaffPortrait
extends TextureRect
## A staff member's portrait (docs/content/portraits.md, "Sizes"), shown only at whole-number
## scales with nearest filtering. [member crop] shows a square window of the portrait at 1:1
## (the face on a 48 px list row) instead of the whole of it.
## Trial (2026-12-29): while [PeopleSwitch] shows 3D figures, a portrait of [constant BODY_SCALE] or
## larger shows the photograph of the 3D person once it is taken.
## Bible: docs/content/portraits.md

## The smallest [member portrait_scale] with a 3D photograph.
const BODY_SCALE: int = 2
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
	add_to_group(PeopleSwitch.FOLLOWERS)
	set_process(false)


## Shows the portrait of [param id] drawn from [param record] (from the cache); an empty
## record clears it.
func show_record(id: StringName, record: Dictionary) -> void:
	_id = id
	_record = record
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(_takes_body())
	if record.is_empty():
		texture = null
		return
	var full: ImageTexture = PortraitCache.texture_for(id, record)
	if crop.has_area():
		var window := AtlasTexture.new()
		window.atlas = full
		window.region = Rect2(crop)
		texture = window
	else:
		texture = full
	_resize()


## Follows [PeopleSwitch]: the 3D person's photograph, or the drawn portrait.
func use_body(_on: bool) -> void:
	show_record(_id, _record)


func _takes_body() -> bool:
	return PeopleSwitch.is_3d and portrait_scale >= BODY_SCALE and not _record.is_empty()


# Waits for the photograph.
func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var picture: ImageTexture = PortraitStudio.picture_of(_record, get_tree())
	if picture == null:
		return
	texture = picture
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(false)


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
