class_name StaffSprite3D
extends AnimatedSprite3D
## One staff member as a lit 2D-HD billboard in a 3D station (docs/content/portraits.md,
## "Full body"): the 128×256 full-body SpriteFrames from [PortraitCache], turned to the camera
## about Y only, shaded so the hall's lights (Ring glow, spotlights) reach it, alpha scissor
## (no sorting flicker), nearest filter with mipmaps, sized so a person stands about 1.8 m with
## the feet on the node's origin, and casting no shadow. Picks front, back or side (side mirrored
## with flip_h when walking left on screen) from the way it moves seen from the camera.
## Drawing costs about 6 ms a picture, so it is done lazily: a sprite asks with
## [method show_person], waits in a queue, and at most one new person is drawn per frame for all
## sprites together, in the pose they hold; every other animation is drawn when first played.
## In the queue, whichever queued sprite processes first builds the head, so a
## paused or hidden head does not stall the queue. The sprite stays hidden until its sheet
## is ready.
## With [method use_body] a 3D figure ([StaffBody3D]) of the same person stands in for the
## billboard, put together on another thread ([PersonJob]); everything else stays as it is.
## Bible: docs/content/portraits.md; art-and-audio ("Characters")

## Metres per sprite pixel: a 224 px tall person (head to boots) stands about 1.8 m.
const PIXEL_SIZE: float = 1.8 / 224.0
## Pixels the sprite is lifted so the boots (BodyPainter.BASELINE) sit on the origin.
const FEET_OFFSET: float = BodyPainter.H * 0.5 - (BodyPainter.BASELINE + 1)
## Below this share of the screen-space motion the person faces front or back, not side.
const SIDE_SHARE: float = 0.6

## Height of the leader's mark above the feet, in metres, and its size per texture pixel.
const MARK_HEIGHT: float = 2.1
const MARK_PIXEL: float = 0.036

## 3D figures put together at the same time.
const AT_ONCE: int = 3

## Sprites waiting for their sheet, oldest first.
static var _queue: Array[StaffSprite3D] = []
## The process frame the last sheet was drawn on.
static var _built_frame: int = -1
## The leader's mark's chevron, drawn once.
static var _mark_texture: ImageTexture = null

## The level of detail of the 3D figure ([PersonLook]); set before [method use_body].
var detail: String = PersonLook.HALL
## The staff id shown, or &"".
var person_id: StringName = &""
var _record: Dictionary = {}
var _pose: String = "idle"
var _direction: String = "front"
var _wanted: bool = true
var _mark: Sprite3D = null
## The 3D figure standing in for the billboard, or null.
var _body: StaffBody3D = null
var _limps: bool = false
var _cover: Material = null
## The 3D figure being put together, or null.
var _job: PersonJob = null


func _init() -> void:
	billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	shaded = true
	double_sided = true
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	alpha_scissor_threshold = 0.5
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	pixel_size = PIXEL_SIZE
	offset = Vector2(0.0, -FEET_OFFSET)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func _exit_tree() -> void:
	_queue.erase(self)


## Shows or hides the leader's mark (M9-07): a double chevron in [param ink] floating above the
## head, unshaded so it reads in the hall's dark.
func set_leader_mark(on: bool, ink: Color = Color.WHITE) -> void:
	if not on:
		if _mark != null:
			_mark.visible = false
		return
	if _mark == null:
		_mark = Sprite3D.new()
		_mark.name = "LeaderMark"
		_mark.texture = _chevron_texture()
		_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_mark.shaded = false
		_mark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_mark.pixel_size = MARK_PIXEL
		_mark.position = Vector3(0.0, MARK_HEIGHT, 0.0)
		_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mark)
	_mark.modulate = ink
	_mark.visible = true


## True while the leader's mark shows.
func has_leader_mark() -> bool:
	return _mark != null and _mark.visible


static func _chevron_texture() -> ImageTexture:
	if _mark_texture != null:
		return _mark_texture
	var image: Image = Image.create(11, 9, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for row: int in [0, 4]:
		for x: int in 11:
			var y: int = row + mini(x, 10 - x) / 2
			for t: int in 2:
				if y + t < 9:
					image.set_pixel(x, y + t, Color.WHITE)
	_mark_texture = ImageTexture.create_from_image(image)
	return _mark_texture


## Stands a 3D figure in for the billboard, or brings the billboard back.
func use_body(on: bool) -> void:
	if on == (_body != null):
		return
	if on:
		_body = StaffBody3D.new()
		_body.name = "Body"
		_body.detail = detail
		_body.set_limp(_limps)
		_body.set_cover(_cover)
		add_child(_body)
		var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
		_body.face(StaffSprite3D.way_of(_direction, flip_h, camera))
		_body.jump()
	else:
		_body.queue_free()
		_body = null
	var record: Dictionary = _record
	_record = {}
	show_person(person_id, record)


## Lets the 3D figure walk with a limp (the sprite has none).
func set_limp(on: bool) -> void:
	_limps = on
	if _body != null:
		_body.set_limp(on)


## Covers the person with [param look], or shows them as they are with null.
func set_cover(look: Material) -> void:
	_cover = look
	material_override = look
	if _body != null:
		_body.set_cover(look)


## The 3D figure standing in for the billboard, or null.
func get_body() -> StaffBody3D:
	return _body


## Shows [param id] drawn from [param record]; the sheet is built on a later frame unless
## the cache has it. An empty record hides the sprite.
func show_person(id: StringName, record: Dictionary) -> void:
	if id == person_id and record == _record and is_ready():
		return
	person_id = id
	_record = record.duplicate()
	sprite_frames = null
	_job = null
	visible = false
	if record.is_empty():
		_queue.erase(self)
		return
	if not _queue.has(self):
		_queue.append(self)


## True once the sheet is built and shown.
func is_ready() -> bool:
	return _body.is_ready() if _body != null else sprite_frames != null


## Shows or hides the sprite; it shows only once its sheet is ready.
func set_wanted(wanted: bool) -> void:
	if _body != null and wanted and not visible:
		_body.jump()
	_wanted = wanted
	visible = wanted and is_ready()


## Plays [param pose] ("idle", "walk", "work", or a [PersonField] movement) facing
## [param direction] ("front", "back", "side"), mirrored when [param left].
func set_pose(pose: String, direction: String, left: bool = false) -> void:
	_pose = pose
	_direction = direction
	flip_h = left and direction == "side"
	if _body != null:
		var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
		_body.face(StaffSprite3D.way_of(direction, flip_h, camera))
	_apply()


## Faces the way of world motion [param motion] as seen from [param camera], walking (or
## [param pose]).
func face_motion(motion: Vector3, camera: Camera3D, pose: String = "walk") -> void:
	if camera == null or motion.length_squared() < 0.000001:
		set_pose(pose, _direction, flip_h)
		return
	var view: Dictionary = StaffSprite3D.direction_of(motion, camera.global_transform.basis)
	var direction: String = view["direction"]
	var left: bool = view["left"]
	set_pose(pose, direction, left)
	if _body != null:
		_body.face(motion)


## The world way someone faces who shows [param direction] (to the left with [param left]) to
## [param camera].
static func way_of(direction: String, left: bool, camera: Camera3D) -> Vector3:
	var basis: Basis = camera.global_transform.basis if camera != null else Basis.IDENTITY
	match direction:
		"side":
			return -basis.x if left else basis.x
		"back":
			return -basis.z
	return basis.z


## The direction a person moving by [param motion] shows to a camera with [param basis]:
## {"direction": "front"|"back"|"side", "left": bool}.
static func direction_of(motion: Vector3, basis: Basis) -> Dictionary:
	var right: float = motion.dot(basis.x)
	var toward: float = motion.dot(basis.z)
	var flat: float = Vector2(right, toward).length()
	if flat > 0.0 and absf(right) / flat >= SIDE_SHARE:
		return {"direction": "side", "left": right < 0.0}
	return {"direction": "front" if toward > 0.0 else "back", "left": false}


## Sheets waiting to be built.
static func pending() -> int:
	return _queue.size()


## Builds the next waiting sheet now, ignoring the one-per-frame limit (tests, captures).
static func build_next() -> void:
	if _queue.is_empty():
		return
	var sprite: StaffSprite3D = _queue.pop_front()
	sprite._build()


func _process(_delta: float) -> void:
	if _queue.is_empty():
		return
	var now: int = Engine.get_process_frames()
	if now == _built_frame:
		return
	_built_frame = now
	for index: int in mini(AT_ONCE, _queue.size()):
		_queue[index]._start_job()
	if _queue[0]._can_build():
		build_next()


## Lets the 3D figure be put together on another thread.
func _start_job() -> void:
	if _body != null and _job == null:
		_job = PersonJob.start(_record, detail)


func _can_build() -> bool:
	return _body == null or (_job != null and _job.is_done())


func _build() -> void:
	if _body != null:
		_body.show_job(_job if _job != null else PersonJob.at_once(_record, detail))
		_job = null
		_apply()
		visible = _wanted
		return
	sprite_frames = PortraitCache.sprite_frames_for(person_id, _record)
	_apply()
	visible = _wanted


func _apply() -> void:
	if _body != null:
		_body.play(_pose)
	if sprite_frames == null:
		return
	# The drawn sheet has none of the PersonField movements: those people stand.
	var pose: String = "idle" if PersonField.has(StringName(_pose)) else _pose
	var anim := StringName(BodyFrames.animation(pose, _direction))
	if not sprite_frames.has_animation(anim):
		if not anim in BodyFrames.animations():
			return
		BodyPainter.add_animation(sprite_frames, _record, pose, _direction)
	if animation != anim:
		var at: int = frame
		animation = anim
		frame = at % sprite_frames.get_frame_count(anim)
	if not is_playing():
		play()
