class_name PortraitStudio
extends SubViewport
## Photographs the 3D people for every portrait: one small room with two lamps, in which each person
## asked for is built from the detailed model, pictured once and taken away again. The pictures are
## kept, so a portrait costs nothing after the first time.
## Bible: docs/content/portraits.md ("3D people")

## What is asked for: the whole picture; the same, small, for a face on a key or a list; or the
## person cut out, to stand before a place.
enum Kind { WHOLE, SMALL, FIGURE }

## Side of a picture and of a small one, in pixels.
const SIDE: int = 512
const SMALL_SIDE: int = 160
## Pictures kept; past this the oldest go, and are taken again as asked.
const LIMIT: int = 240
## The camera's distance and opening, in metres and degrees: a long lens, so that a face is as flat
## as in the drawn portraits, on the 96 rows of [PortraitCanvas].
const AWAY: float = 4.0
const OPENING: float = 6.2
## The metres that a picture shows from there.
const SHOWN: float = 0.4333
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

static var _pictures: Dictionary[String, ImageTexture] = {}
static var _studio: PortraitStudio = null
static var _grounds: Dictionary[int, Image] = {}
static var _blank: ImageTexture = null

## What is asked for and not taken yet, by its key: the record, the kind and who to tell.
var _asked: Dictionary[String, Order] = {}
var _now: Order = null
var _job: PersonJob = null
var _body: StaffBody3D = null
var _wait: int = 0
var _camera := Camera3D.new()
var _lamp: DirectionalLight3D = null


## The picture of [param record], or null until it is taken; it is asked for, and
## [param on_ready] is called once it can be had.
static func picture_of(
	record: Dictionary, kind: Kind = Kind.WHOLE, on_ready: Callable = Callable()
) -> ImageTexture:
	var key: String = _key(record, kind)
	if _pictures.has(key):
		return _pictures[key]
	var studio: PortraitStudio = _open()
	if not studio._asked.has(key):
		studio._asked[key] = Order.new(record.duplicate(), kind)
	var order: Order = studio._asked[key]
	if on_ready.is_valid() and not on_ready in order.waiting:
		order.waiting.append(on_ready)
	return null


## The ground of the pictures with nobody before it, to show until one is there.
static func blank() -> ImageTexture:
	if _blank == null:
		_blank = ImageTexture.create_from_image(PortraitCanvas.background())
	return _blank


## Pictures asked for and not taken yet.
static func pending() -> int:
	return _studio._asked.size() if is_instance_valid(_studio) else 0


static func _open() -> PortraitStudio:
	if not is_instance_valid(_studio):
		_studio = PortraitStudio.new()
		_studio.name = "PortraitStudio"
		_studio.process_mode = Node.PROCESS_MODE_ALWAYS
		PeopleStyle.tree().root.add_child.call_deferred(_studio)
	return _studio


static func _key(record: Dictionary, kind: Kind) -> String:
	return "%d/%d" % [PersonLook.own_seed(record), kind]


func _init() -> void:
	size = Vector2i(SIDE, SIDE)
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	transparent_bg = true
	_lamp = furnish(self, _camera)


## Puts [param camera] and the two lamps in [param room]; returns the lamp that casts the shadows.
static func furnish(room: SubViewport, camera: Camera3D) -> DirectionalLight3D:
	camera.fov = OPENING
	room.add_child(camera)
	var lamp: DirectionalLight3D = _light(room, LAMP, LAMP_COLOUR, LAMP_LIGHT)
	lamp.shadow_enabled = true
	lamp.shadow_blur = 2.0
	lamp.shadow_normal_bias = 2.5
	lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_light(room, FILL, FILL_COLOUR, FILL_LIGHT)
	return lamp


## Stands [param body], the figure of [param record], for its portrait, with [param camera] on the
## middle of its face and [param lamp]'s shadows reaching as far.
static func aim(
	body: StaffBody3D, record: Dictionary, camera: Camera3D, lamp: DirectionalLight3D
) -> void:
	body.face(Vector3(sin(deg_to_rad(TURN)), 0.0, cos(deg_to_rad(TURN))))
	body.stand_still()
	var view: Vector2 = Vector2(body.eye_height() - BELOW_EYES, SHOWN)
	var side: float = body.face_side()
	if AlienFigure.has(record):
		# Framed round the whole shape, shoulders and all, not only the face.
		view = AlienFigure.view(record)
		side = 0.0
	camera.position = Vector3(side, view.x, AWAY * view.y / SHOWN)
	lamp.directional_shadow_max_distance = camera.position.z + 1.0


static func _light(
	room: SubViewport, from: Vector3, colour: Color, energy: float
) -> DirectionalLight3D:
	var lamp := DirectionalLight3D.new()
	room.add_child(lamp)
	lamp.look_at_from_position(from, Vector3.ZERO)
	lamp.light_color = colour
	lamp.light_energy = energy
	return lamp


func _process(_delta: float) -> void:
	if _body != null:
		_wait -= 1
		if _wait == 0:
			render_target_update_mode = SubViewport.UPDATE_ONCE
			RenderingServer.frame_post_draw.connect(_take, CONNECT_ONE_SHOT)
		return
	if _now == null and not _asked.is_empty():
		_now = _next()
	if _now == null:
		return
	if _job == null:
		_job = PersonJob.start(_now.record, PersonLook.NEAR)
	elif _job.is_done():
		_seat()


## The large pictures go first: somebody is looking at them.
func _next() -> Order:
	for order: Order in _asked.values():
		if order.kind != Kind.SMALL:
			return order
	return _asked.values()[0]


func _seat() -> void:
	_body = StaffBody3D.new()
	_body.detail = PersonLook.NEAR
	add_child(_body)
	_body.show_job(_job)
	_job = null
	aim(_body, _now.record, _camera, _lamp)
	_wait = SETTLE


func _take() -> void:
	var figure: Image = get_texture().get_image()
	figure.convert(Image.FORMAT_RGBA8)
	var record: Dictionary = _now.record
	if _now.kind == Kind.FIGURE:
		figure.generate_mipmaps()
		_keep(record, Kind.FIGURE, figure)
	else:
		_keep(record, Kind.WHOLE, _before_ground(figure, SIDE))
		_keep(record, Kind.SMALL, _before_ground(figure, SMALL_SIDE))
	_now = null
	_body.queue_free()
	_body = null


## [param figure] at [param side] pixels before the portraits' ground.
static func _before_ground(figure: Image, side: int) -> Image:
	if not _grounds.has(side):
		var ground: Image = PortraitCanvas.background().duplicate()
		ground.convert(Image.FORMAT_RGBA8)
		ground.resize(side, side, Image.INTERPOLATE_CUBIC)
		_grounds[side] = ground
	var shown: Image = figure
	if side != figure.get_width():
		shown = figure.duplicate()
		shown.resize(side, side, Image.INTERPOLATE_LANCZOS)
	var out: Image = _grounds[side].duplicate()
	out.blend_rect(shown, Rect2i(0, 0, side, side), Vector2i.ZERO)
	out.generate_mipmaps()
	return out


## Keeps [param image] and tells who waited for it.
func _keep(record: Dictionary, kind: Kind, image: Image) -> void:
	while _pictures.size() >= LIMIT:
		_pictures.erase(_pictures.keys()[0])
	var key: String = _key(record, kind)
	_pictures[key] = ImageTexture.create_from_image(image)
	var order: Order = _asked.get(key)
	_asked.erase(key)
	for told: Callable in order.waiting if order != null else []:
		if told.is_valid():
			told.call()


## One picture asked for.
class Order:
	extends RefCounted

	var record: Dictionary = {}
	var kind: Kind = Kind.WHOLE
	var waiting: Array[Callable] = []

	func _init(who: Dictionary, what: Kind) -> void:
		record = who
		kind = what
