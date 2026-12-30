class_name PersonDetails
extends RefCounted
## What a photographed person wears on the chest (trial, 2026-12-29): the badge, stripe,
## stethoscope, straps and the like that [PortraitPartsOutfit] draws, at the drawn portrait's own
## places. They are strips of art/3d/people/details.png (tools/people/details.py), laid over one
## another here.
## Bible: docs/content/portraits.md ("Uniform variant by field")

const SHEET: Texture2D = preload("res://art/3d/people/details.png")
## The strips of the sheet, from the top.
const STRIPS: Array[String] = [
	"badge",
	"badge_orange",
	"badge_blue",
	"stripe",
	"stethoscope",
	"radio",
	"straps",
	"tags",
	"pens",
	"patch_red",
	"patch_orange",
	"patch_blue",
	"cross",
	"pips",
	"ribbons",
]
## What each uniform has, by field and variant.
const WORN: Dictionary[String, Array] = {
	"military standard": ["patch_red"],
	"military expedition": ["radio", "patch_red"],
	"military casual": ["tags"],
	"military officer": ["pips"],
	"military command": ["ribbons"],
	"science labcoat": ["pens"],
	"science shirt_tie": ["badge"],
	"science overalls": ["straps", "patch_blue"],
	"science casual": ["badge_blue"],
	"engineering coverall": ["patch_orange"],
	"engineering jacket": ["stripe"],
	"engineering casual": ["badge_orange"],
	"medicine scrubs": ["stethoscope", "badge"],
	"medicine labcoat": ["badge"],
	"medicine fatigues": ["cross"],
}
## Rows of the drawn portrait on a strip.
const ROWS: int = 28

static var _made: Dictionary[String, ImageTexture] = {}


## The names of the details on [param record]'s uniform.
static func worn(record: Dictionary) -> Array:
	return WORN.get(_uniform(record), [])


## The details of [param record]'s uniform as one picture, or null when it has none.
static func picture_of(record: Dictionary) -> ImageTexture:
	var names: Array = worn(record)
	if names.is_empty():
		return null
	var key: String = _uniform(record)
	if not _made.has(key):
		_made[key] = _lay(names)
	return _made[key]


static func _uniform(record: Dictionary) -> String:
	return "%s %s" % [record.get("field", ""), record.get("variant", "")]


static func _lay(names: Array) -> ImageTexture:
	var sheet: Image = SHEET.get_image()
	sheet.convert(Image.FORMAT_RGBA8)
	var strip := Vector2i(sheet.get_width(), sheet.get_height() / STRIPS.size())
	var out := Image.create_empty(strip.x, strip.y, false, Image.FORMAT_RGBA8)
	for name: String in names:
		var from := Vector2i(0, STRIPS.find(name) * strip.y)
		out.blend_rect(sheet, Rect2i(from, strip), Vector2i.ZERO)
	out.generate_mipmaps()
	return ImageTexture.create_from_image(out)
