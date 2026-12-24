class_name PlaceBackdrop
extends Node
## The pictures that stand behind a caller (CallerPlace), PortraitRenderer.BACKDROP_SIZE pixels
## a side: a drawn one for the hall, the office and the dark room (tools/portraits/places.py),
## and for a world a view from the ground of the same 3D set the Drone films, reduced to the
## portrait's pixels and toned down so the face stands out. A world is drawn once, while the
## link opens, and kept. Without a renderer (headless) a world has no picture.
## Bible: docs/content/portraits.md ("Places behind a caller")

## The picture of [param place] is ready.
signal drawn(place: StringName, picture: Texture2D)

const DRAWN: Dictionary[StringName, String] = {
	&"hall": "res://art/portrait_places/gate_hall.png",
	&"office": "res://art/portrait_places/committee_office.png",
	&"dark_room": "res://art/portrait_places/dark_room.png",
}
## Most worlds kept.
const LIMIT: int = 12
## A world is rendered this many times larger, then reduced.
const OVERSIZE: int = 2
## Frames to wait after the set is added, so the renderer draws it fully.
const SETTLE_FRAMES: int = 3
## Brightness and saturation left in a world's picture, and its contrast.
const BRIGHTNESS: float = 0.8
const CONTRAST: float = 1.0
const SATURATION: float = 0.85

## World pictures of the game [member _game], by world id.
static var _worlds: Dictionary[StringName, Texture2D] = {}
static var _game: int = 0

var _drawing: StringName = &""


## The picture of [param place] when there is one now, else null; a world's is then drawn and
## announced by [signal drawn].
func picture_of(state: GameState, place: StringName) -> Texture2D:
	_keep_game(state.random.base_seed)
	var picture: Texture2D = kept(place)
	if picture == null and not place.is_empty() and place != _drawing:
		_draw_world(state, place)
	return picture


## The picture of [param place] if it needs no drawing, else null.
func kept(place: StringName) -> Texture2D:
	if DRAWN.has(place):
		return load(DRAWN[place])
	return _worlds.get(place)


## Two games can use the same id for different worlds, so a new game starts with none.
static func _keep_game(base_seed: int) -> void:
	if base_seed != _game:
		_worlds.clear()
		_game = base_seed


func _draw_world(state: GameState, world_id: StringName) -> void:
	if not DroneCamera.can_render() or not is_inside_tree():
		return
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	if facts == null:
		return
	var game: int = _game
	_drawing = world_id
	var image: Image = await _render(MenuWorldSet.ground_view(facts))
	if _drawing == world_id:
		_drawing = &""
	if image == null or game != _game:
		return
	if _worlds.size() >= LIMIT:
		_worlds.clear()
	_worlds[world_id] = ImageTexture.create_from_image(image)
	drawn.emit(world_id, _worlds[world_id])


## The picture of [param spec]; null when this node left the tree meanwhile.
func _render(spec: DroneSetSpec) -> Image:
	var view := SubViewport.new()
	view.size = Vector2i.ONE * PortraitRenderer.BACKDROP_SIZE * OVERSIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var world: Node3D = DroneSetRenderer.build(spec)
	view.add_child(world)
	add_child(view)
	(world.get_node(^"Camera") as Camera3D).make_current()
	for frame: int in SETTLE_FRAMES:
		await get_tree().process_frame
		if not is_inside_tree():
			view.queue_free()
			return null
	await RenderingServer.frame_post_draw
	var image: Image = view.get_texture().get_image()
	view.queue_free()
	return reduced(image)


## [param image] at the portrait's pixel size, toned down behind the face.
static func reduced(image: Image) -> Image:
	image.convert(Image.FORMAT_RGB8)
	var side: int = PortraitRenderer.BACKDROP_SIZE
	image.resize(side, side, Image.INTERPOLATE_TRILINEAR)
	image.adjust_bcs(BRIGHTNESS, CONTRAST, SATURATION)
	return image
