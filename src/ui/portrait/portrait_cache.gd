class_name PortraitCache
extends RefCounted
## Portrait textures drawn once per staff member and kept: keyed by id, redrawn only when
## that id's appearance record changes (docs/content/portraits.md, "The appearance record").
## Full-body sprite sheets are kept the same way (sprite_frames_for()).
## Bible: docs/content/portraits.md

## Most portraits kept; past this the cache is emptied and refilled as asked.
const LIMIT: int = 512

## Added to an id for the portrait on a transparent ground, and for that one in shadow.
const FIGURE: String = "#figure"
const SHADOW: String = "#shadow"

static var _textures: Dictionary[StringName, ImageTexture] = {}
static var _records: Dictionary[StringName, Dictionary] = {}
static var _bodies: Dictionary[StringName, SpriteFrames] = {}
static var _body_records: Dictionary[StringName, Dictionary] = {}


## The portrait texture of [param id] for [param record], drawn on first ask.
static func texture_for(id: StringName, record: Dictionary) -> ImageTexture:
	if _textures.has(id) and _records[id] == record:
		return _textures[id]
	return _keep(id, record, PortraitPainter.paint(record))


## The portrait of [param id] on a transparent ground, to stand before a place; with
## [param in_shadow] only its outline can be made out.
static func figure_for(id: StringName, record: Dictionary, in_shadow: bool = false) -> ImageTexture:
	var key := StringName(String(id) + (SHADOW if in_shadow else FIGURE))
	if _textures.has(key) and _records[key] == record:
		return _textures[key]
	return _keep(key, record, PortraitPainter.paint_figure(record, in_shadow))


## The full-body SpriteFrames of [param id] for [param record]. They start empty: StaffSprite3D
## draws each animation into them (BodyPainter.add_animation()) the first time it is played.
static func sprite_frames_for(id: StringName, record: Dictionary) -> SpriteFrames:
	if _bodies.has(id) and _body_records[id] == record:
		return _bodies[id]
	if _bodies.size() >= LIMIT:
		clear()
	var frames: SpriteFrames = BodyPainter.empty_frames()
	_bodies[id] = frames
	_body_records[id] = record.duplicate()
	return frames


## True when [param id] has a texture kept.
static func has(id: StringName) -> bool:
	return _textures.has(id)


## Number of textures kept.
static func size() -> int:
	return _textures.size()


## Forgets every texture.
static func clear() -> void:
	_textures.clear()
	_records.clear()
	_bodies.clear()
	_body_records.clear()


static func _keep(id: StringName, record: Dictionary, image: Image) -> ImageTexture:
	if _textures.size() >= LIMIT:
		clear()
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	_textures[id] = texture
	_records[id] = record.duplicate()
	return texture
