class_name LivePortrait
extends SubViewport
## Somebody on a video link, filmed as they move: the person [PortraitStudio] photographs, in the
## same place under the same lamps and cut out the same way, with a face that acts
## ([FaceActing], [FaceMoves]). It is put together on another thread; the photograph shows until
## [signal came_on]. It is filmed [constant RATE] times a second, and not at all off the screen.
## Bible: docs/content/portraits.md ("Moving faces")

## The first picture can be shown.
signal came_on

## Pictures a second.
const RATE: float = 30.0
## The largest side filmed, in pixels.
const MOST: int = 512
## The shares of the head's turn that the neck and the skull take.
const NECK_SHARE: float = 0.4
## How far the chest leans with the breath, in degrees.
const BREATH_LEAN: float = 0.55

## What the face does.
var acting: FaceActing = null
## Gives what is heard of the voice now, as [method FaceActing.advance] takes it; not set for
## somebody who says nothing.
var voice: Callable = Callable()

var _record: Dictionary = {}
var _job: PersonJob = null
var _body: StaffBody3D = null
var _camera := Camera3D.new()
var _lamp: DirectionalLight3D = null
var _eyes: ShaderMaterial = null
## Each bone that turns: its rest in the figure's pose, and its axes in the figure.
var _bones: Dictionary[StringName, Array] = {}
var _since: float = 0.0
var _filmed: int = 0


## A live portrait of [param record].
static func of(record: Dictionary) -> LivePortrait:
	var live := LivePortrait.new()
	live.name = "LivePortrait"
	live._record = record.duplicate()
	live.acting = FaceActing.of(PersonLook.own_seed(record))
	return live


func _init() -> void:
	size = Vector2i(PortraitStudio.SMALL_SIDE, PortraitStudio.SMALL_SIDE)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_lamp = PortraitStudio.furnish(self, _camera)


## True when it films somebody who looks as [param record] says.
func is_of(record: Dictionary) -> bool:
	return _record == record


## True once there is a picture.
func is_on() -> bool:
	return _filmed > PortraitStudio.SETTLE


## Films pictures of [param side] pixels.
func set_side(side: float) -> void:
	var wanted: int = clampi(roundi(side), 32, MOST)
	if size.x != wanted:
		size = Vector2i(wanted, wanted)


func _process(delta: float) -> void:
	if _body == null:
		_build()
		return
	_since += delta
	if _since < 1.0 / RATE - 0.002 and _filmed > 0:
		return
	var heard := Vector2.ZERO
	if voice.is_valid():
		heard = voice.call()
	acting.advance(minf(_since, 0.1), heard)
	_since = 0.0
	pose()
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_filmed += 1
	if _filmed == PortraitStudio.SETTLE + 1:
		came_on.emit()


func _build() -> void:
	if _job == null:
		_job = PersonJob.start(_record, PersonLook.NEAR, true)
	elif _job.is_done():
		_seat()


func _seat() -> void:
	_body = StaffBody3D.new()
	_body.detail = PersonLook.NEAR
	add_child(_body)
	_body.show_job(_job)
	_job = null
	PortraitStudio.aim(_body, _record, _camera, _lamp)
	var skeleton: Skeleton3D = _body.get_skeleton()
	for bone: StringName in [&"chest", &"neck", &"skull"]:
		var index: int = skeleton.find_bone(bone)
		_bones[bone] = [
			index,
			skeleton.get_bone_pose_rotation(index),
			skeleton.get_bone_global_pose(index).basis.orthonormalized()
		]
	var mesh: ArrayMesh = _body.get_mesh()
	for surface: int in mesh.get_surface_count():
		var made := mesh.surface_get_material(surface) as ShaderMaterial
		if made != null and made.shader in [PersonStudioLook.EYES, AlienInks.STUDIO_EYE]:
			_eyes = made


## Puts what [member acting] says on the figure.
func pose() -> void:
	var face: MeshInstance3D = _body.get_face()
	for i: int in FaceMoves.NAMES.size():
		face.set_blend_shape_value(i, acting.moves[FaceMoves.NAMES[i]])
	if _eyes != null:
		_eyes.set_shader_parameter(&"look", acting.look)
	_turn(&"chest", Vector3(-acting.breath * BREATH_LEAN, 0.0, 0.0))
	_turn(&"neck", acting.head * NECK_SHARE + Vector3(acting.breath * BREATH_LEAN * 0.7, 0.0, 0.0))
	_turn(&"skull", acting.head * (1.0 - NECK_SHARE))


## Turns [param bone] by [param by] degrees from its rest: down, to its left and over.
func _turn(bone: StringName, by: Vector3) -> void:
	var rest: Array = _bones[bone]
	var still: Quaternion = rest[1]
	var axes: Basis = rest[2]
	var turned: Basis = Basis.from_euler(by * (PI / 180.0))
	var skeleton: Skeleton3D = _body.get_skeleton()
	var index: int = rest[0]
	skeleton.set_bone_pose_rotation(
		index, still * Quaternion((axes.inverse() * turned * axes).orthonormalized())
	)
