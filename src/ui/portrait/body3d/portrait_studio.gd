class_name PortraitStudio
extends SubViewport
## Photographs 3D people for the large portraits (trial, 2026-12-29): one small room with two
## lamps, in which each person asked for is built from the detailed model,
## pictured once and taken away again. The pictures are kept, so a portrait costs nothing after the
## first time.
## Bible: docs/content/portraits.md ("Sizes")

## Side of a picture, in pixels: twice the largest portrait shown.
const SIDE: int = 512
## Pictures kept; past this they are forgotten and taken again as asked.
const LIMIT: int = 64
## The camera's distance and opening, in metres and degrees: a long lens, so that a face is as flat
## as in the drawn portraits, on the 96 rows of [PortraitCanvas].
const AWAY: float = 4.0
const OPENING: float = 6.2
## The middle of the picture under the eyes.
const BELOW_EYES: float = 0.032
## The head's turn toward the lamp, as [PortraitHead] draws it, in degrees.
const TURN: float = -5.0
## The two lamps: from where, their colour and how bright.
const LAMP := Vector3(-0.9, 0.75, 1.3)
const LAMP_COLOUR := Color(1.0, 0.95, 0.88)
const LAMP_LIGHT: float = 1.05
const FILL := Vector3(1.2, 0.1, 0.8)
const FILL_COLOUR := Color(0.75, 0.85, 1.0)
const FILL_LIGHT: float = 0.13
## Frames a person stands before the picture is taken, so that the pose has settled.
const SETTLE: int = 2

static var _pictures: Dictionary[int, ImageTexture] = {}
static var _studio: PortraitStudio = null

var _asked: Array[Dictionary] = []
var _body: StaffBody3D = null
var _wait: int = 0
var _camera := Camera3D.new()


## The picture of [param record], or null until it is taken; [param tree] is where the studio
## stands. It asks for the picture, so call again on a later frame.
static func picture_of(record: Dictionary, tree: SceneTree) -> ImageTexture:
	var key: int = PersonLook.own_seed(record)
	if _pictures.has(key):
		return _pictures[key]
	if DisplayServer.get_name() == "headless":
		return null
	if _studio == null or not is_instance_valid(_studio):
		_studio = PortraitStudio.new()
		_studio.name = "PortraitStudio"
		tree.root.add_child.call_deferred(_studio)
	if not record in _studio._asked:
		_studio._asked.append(record)
	return null


func _init() -> void:
	size = Vector2i(SIDE, SIDE)
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_camera.fov = OPENING
	add_child(_camera)
	transparent_bg = true
	var lamp: DirectionalLight3D = _light(LAMP, LAMP_COLOUR, LAMP_LIGHT)
	lamp.shadow_enabled = true
	lamp.shadow_blur = 2.0
	lamp.shadow_normal_bias = 2.5
	lamp.directional_shadow_max_distance = AWAY + 1.0
	lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_light(FILL, FILL_COLOUR, FILL_LIGHT)


func _light(from: Vector3, colour: Color, energy: float) -> DirectionalLight3D:
	var lamp := DirectionalLight3D.new()
	add_child(lamp)
	lamp.look_at_from_position(from, Vector3.ZERO)
	lamp.light_color = colour
	lamp.light_energy = energy
	return lamp


func _process(_delta: float) -> void:
	if _body == null:
		if not _asked.is_empty():
			_seat(_asked[0])
		return
	_wait -= 1
	if _wait == 0:
		render_target_update_mode = SubViewport.UPDATE_ONCE
		RenderingServer.frame_post_draw.connect(_take, CONNECT_ONE_SHOT)


func _seat(record: Dictionary) -> void:
	_body = StaffBody3D.new()
	_body.detail = PersonLook.NEAR
	add_child(_body)
	_body.show_record(record)
	_body.face(Vector3(sin(deg_to_rad(TURN)), 0.0, cos(deg_to_rad(TURN))))
	_body.stand_still()
	var eyes: float = _body.eye_height()
	_camera.position = Vector3(0.0, eyes - BELOW_EYES, AWAY)
	_wait = SETTLE


func _take() -> void:
	if _pictures.size() >= LIMIT:
		_pictures.clear()
	var figure: Image = get_texture().get_image()
	figure.convert(Image.FORMAT_RGBA8)
	var image: Image = PortraitCanvas.background().duplicate()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(SIDE, SIDE, Image.INTERPOLATE_CUBIC)
	image.blend_rect(figure, Rect2i(0, 0, SIDE, SIDE), Vector2i.ZERO)
	image.generate_mipmaps()
	var record: Dictionary = _asked.pop_front()
	_pictures[PersonLook.own_seed(record)] = ImageTexture.create_from_image(image)
	_body.queue_free()
	_body = null
