class_name StaffBody3D
extends Node3D
## One member of staff as a 3D figure, built from the same appearance record as
## the sprite and standing in for it under a [StaffSprite3D]: feet on the origin, facing any way,
## lit by and casting shadows in the scene, with moving idle, walk, work and seated cycles. The
## walk is the person's own ([PersonGait], [PersonWalk]), played as fast as the figure moves so that
## the feet do not slide. [member detail] picks the model: the base's cut-away, the hall or a
## portrait ([PersonLook]).
## A movement of [PersonField] comes with the things it is done with.
## Bible: docs/content/portraits.md; art-and-audio ("Characters")

## Seconds one movement takes to blend into the next.
const BLEND: float = 0.25
## The same into or out of a [PersonField] movement: the hands come from further.
const FIELD_BLEND: float = 0.45
## How fast a figure turns, radians a second.
const TURN_SPEED: float = 7.0
## Slowest and fastest a walk is played, and the speed (m/s) above which a move is a jump.
const HASTE_RANGE := Vector2(0.45, 2.4)
const JUMP_SPEED: float = 12.0
## How fast the walk follows a change of speed, shares a second.
const HASTE_GAIN: float = 8.0
## The movements a [BodyFrames] pose can ask for, besides those of [PersonField]; any other stands
## still.
const CYCLES: Array[StringName] = [&"idle", &"walk", &"work", &"sit_work", &"sit", &"rest"]
## The eyes above the skull's joint, in metres.
const EYES_ABOVE: float = 0.06
## The middle of the face from there: up to the eyes and forward to the cheeks.
const FACE_FROM_SKULL := Vector3(0.0, EYES_ABOVE, 0.07)
## The name of the person's own walk, in the library "own".
const OWN: StringName = &"own"
const OWN_WALK: StringName = &"own/walk"

## The model's level of detail; set before the figure is built.
var detail: String = PersonLook.HALL

var _record: Dictionary = {}
var _limps: bool = false
var _pace: float = 1.0
var _haste: float = 1.0
var _last := Vector3.INF
var _player: AnimationPlayer = null
var _mesh: MeshInstance3D = null
## The part of a live portrait that moves ([FaceMoves]), or null.
var _face: MeshInstance3D = null
var _cover: Material = null
## What the movement playing is done with ([PersonField]), or null.
var _things: Node3D = null
var _cycle: StringName = &"idle"
var _yaw: float = 0.0
var _is_placed: bool = false


## Builds the figure of [param record] now, replacing the one shown.
func show_record(record: Dictionary) -> void:
	show_job(PersonJob.at_once(record, detail))


## Shows the person [param job] has put together, replacing the one shown.
func show_job(job: PersonJob) -> void:
	var record: Dictionary = job.record
	_record = record
	_mesh = null
	_things = null
	for child: Node in get_children():
		child.queue_free()
	var model: Node3D = job.pieces.instantiate()
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var skin: Skin = _strip(skeleton)
	_mesh = _hang(skeleton, "Person", job.mesh(), skin)
	_mesh.material_override = _cover
	_face = _hang(skeleton, "Face", job.face(), skin) if job.is_live else null
	add_child(model)
	scale = AlienFigure.scale(record) if _is_alien() else Vector3.ONE * PersonLook.scale(record)
	_player = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for cycle: StringName in _player.get_animation_list():
		_player.get_animation(cycle).loop_mode = Animation.LOOP_LINEAR
	_player.playback_default_blend_time = BLEND
	_learn_walk()
	_start(0.0)
	# Two people side by side never move in step.
	_player.seek(
		float(PersonLook.own_seed(record) % 1000) / 1000.0 * _player.current_animation_length
	)


## True once a figure is built.
func is_ready() -> bool:
	return _mesh != null


## The figure's mesh, or null.
func get_mesh() -> ArrayMesh:
	return _mesh.mesh as ArrayMesh if _mesh != null else null


## The part of a live portrait that moves, or null.
func get_face() -> MeshInstance3D:
	return _face


## The figure's skeleton.
func get_skeleton() -> Skeleton3D:
	return _mesh.get_parent() as Skeleton3D


## The cycle playing, one of [constant CYCLES].
func cycle() -> StringName:
	return _cycle


## What the movement playing is done with: a camera, a laptop on its case; null for nothing.
func things() -> Node3D:
	return _things


## Covers the whole figure with [param look], or shows it as it is with null (the Drone's thermal
## camera).
func set_cover(look: Material) -> void:
	_cover = look
	if _mesh != null:
		_mesh.material_override = look


## Plays the movement of [param pose] (a [BodyFrames] pose or a [PersonField] movement).
func play(pose: String) -> void:
	var wanted := StringName(pose)
	if not wanted in CYCLES and not (PersonField.has(wanted) and not _is_alien()):
		wanted = &"idle"
	if wanted == _cycle:
		return
	var is_field: bool = PersonField.has(wanted) or PersonField.has(_cycle)
	_cycle = wanted
	if _player != null:
		_start(FIELD_BLEND if is_field else BLEND)


## Walks with a limp from now on, or no longer.
func set_limp(on: bool) -> void:
	if on == _limps:
		return
	_limps = on
	if _player != null:
		_learn_walk()
		_player.play(_named(_cycle))


## Turns the figure to face [param way] (a world direction); at once the first time.
func face(way: Vector3) -> void:
	if Vector2(way.x, way.z).length_squared() < 0.000001:
		return
	_yaw = atan2(way.x, way.z)
	if not _is_placed:
		rotation.y = _yaw
		_is_placed = true


## Holds the first moment of standing, for a photograph.
func stand_still() -> void:
	_player.play(_named(&"idle"))
	_player.seek(0.0, true)
	_player.pause()
	set_process(false)


## The height of the eyes, in metres.
func eye_height() -> float:
	var skeleton := _mesh.get_parent() as Skeleton3D
	var skull: int = skeleton.find_bone("skull")
	return (skeleton.get_bone_global_rest(skull).origin.y + EYES_ABOVE) * scale.y


## How far to the right the middle of the face is as the figure now stands, in metres: a pose leans
## and the head turns, so it is seldom right above the feet.
func face_side() -> float:
	var skeleton := _mesh.get_parent() as Skeleton3D
	var skull: int = skeleton.find_bone("skull")
	var from_rest: Transform3D = (
		skeleton.get_bone_global_pose(skull) * skeleton.get_bone_global_rest(skull).affine_inverse()
	)
	var middle: Vector3 = skeleton.get_bone_global_rest(skull).origin + FACE_FROM_SKULL
	return (skeleton.global_transform * from_rest * middle).x - global_position.x


## Forgets where the figure faced, so that the next [method face] is at once.
func jump() -> void:
	_is_placed = false


func _process(delta: float) -> void:
	if _player == null or delta <= 0.0:
		return
	var seen: bool = is_visible_in_tree()
	_player.active = seen
	if not seen:
		_last = Vector3.INF
		return
	rotation.y = rotate_toward(rotation.y, _yaw, TURN_SPEED * delta)
	if _cycle != &"walk":
		_player.speed_scale = 1.0
		_last = global_position
		return
	_haste = lerpf(_haste, _wanted_haste(delta), minf(1.0, HASTE_GAIN * delta))
	_player.speed_scale = _haste


## Plays the movement wanted, [param blend] seconds from the one before, with its things in hand.
func _start(blend: float) -> void:
	if _things != null:
		_things.queue_free()
		_things = null
	if PersonField.has(_cycle):
		var skeleton := _mesh.get_parent() as Skeleton3D
		PersonField.teach(_player, skeleton, str(_record.get("sex", AppearanceRules.SEXES[0])))
		_things = PersonField.equip(skeleton, _cycle)
	_player.play(_named(_cycle), blend)


## How fast the walk must play for the feet to keep up with the figure.
func _wanted_haste(delta: float) -> float:
	var speed: float = global_position.distance_to(_last) / delta if _last.is_finite() else 0.0
	_last = global_position
	if speed <= 0.01 or speed > JUMP_SPEED:
		return _haste
	var size: float = global_basis.get_scale().y
	return clampf(speed / (_pace * size), HASTE_RANGE.x, HASTE_RANGE.y)


## Gives the player this person's own walk.
func _learn_walk() -> void:
	var skeleton := _mesh.get_parent() as Skeleton3D
	var walk: PersonWalk = PersonWalk.make(
		_player.get_animation(_model_cycle(&"walk")), skeleton, PersonGait.of(_record), _limps
	)
	_pace = walk.pace
	if _player.has_animation_library(OWN):
		_player.stop(true)
		_player.remove_animation_library(OWN)
	var library := AnimationLibrary.new()
	library.add_animation(&"walk", walk.animation)
	_player.add_animation_library(OWN, library)


func _named(wanted: StringName) -> StringName:
	if PersonField.has(wanted):
		return PersonField.named(wanted)
	return OWN_WALK if wanted == &"walk" else _model_cycle(wanted)


## The model's own name for the movement [param wanted].
func _model_cycle(wanted: StringName) -> StringName:
	return AlienFigure.movement(_record, wanted) if _is_alien() else wanted


func _is_alien() -> bool:
	return AlienFigure.has(_record)


static func _hang(
	skeleton: Skeleton3D, title: String, mesh: ArrayMesh, skin: Skin
) -> MeshInstance3D:
	var hung := MeshInstance3D.new()
	hung.name = title
	hung.mesh = mesh
	hung.skin = skin
	skeleton.add_child(hung)
	hung.skeleton = ^".."
	return hung


## Takes the pieces out of a fresh model; returns their skin.
static func _strip(skeleton: Skeleton3D) -> Skin:
	var skin: Skin = null
	for child: Node in skeleton.get_children():
		var piece := child as MeshInstance3D
		if piece != null:
			skin = piece.skin
			piece.free()
	return skin
