class_name PortraitStudio
extends SubViewport
## Photographs 3D people for the large portraits (trial, 2026-12-29): one small room with three
## lamps, in which each person asked for is built from the detailed model, pictured once and taken
## away again. The pictures are kept, so a portrait costs nothing after the first time.
## Bible: docs/content/portraits.md ("Sizes")

## Side of a picture, in pixels: twice the largest portrait shown.
const SIDE: int = 512
## Pictures kept; past this they are forgotten and taken again as asked.
const LIMIT: int = 64
## The ground of the drawn portraits.
const GROUND := Color("#17202c")
## The camera's place before the eyes and its opening, in metres and degrees.
const AWAY: float = 2.4
const OPENING: float = 12.0
const BELOW_EYES: float = 0.045
## The head's turn away from the camera, in degrees.
const TURN: float = 6.0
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
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = GROUND
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("#8d9ab0")
	air.environment.ambient_light_energy = 0.5
	add_child(air)
	_lamp(Vector3(-32.0, -38.0, 0.0), Color("#ffe9cf"), 0.8, true)
	_lamp(Vector3(-8.0, 55.0, 0.0), Color("#a9c2e6"), 0.28, false)
	_lamp(Vector3(-25.0, 160.0, 0.0), Color("#cfe0ff"), 0.7, false)


func _lamp(turned: Vector3, ink: Color, energy: float, shadows: bool) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = turned
	lamp.light_color = ink
	lamp.light_energy = energy
	lamp.shadow_enabled = shadows
	lamp.directional_shadow_max_distance = 4.0
	add_child(lamp)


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
	var image: Image = get_texture().get_image()
	image.generate_mipmaps()
	var record: Dictionary = _asked.pop_front()
	_pictures[PersonLook.own_seed(record)] = ImageTexture.create_from_image(image)
	_body.queue_free()
	_body = null
