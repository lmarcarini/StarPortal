class_name StaffBody3D
extends Node3D
## One member of staff as a 3D figure (trial, 2026-12-28), built from the same appearance record as
## the sprite and standing in for it under a [StaffSprite3D]: feet on the origin, facing any way,
## lit by and casting shadows in the scene, with moving idle, walk and work cycles.
## Bible: docs/content/portraits.md; art-and-audio ("Characters")

## Seconds one movement takes to blend into the next.
const BLEND: float = 0.25
## How fast a figure turns, radians a second.
const TURN_SPEED: float = 7.0
## Walking speed (m/s) the walk cycle is made for.
const WALK_PACE: float = 1.3
## The movement for each pose of the sprite's; the seated ones have none yet.
const CYCLES: Dictionary[String, StringName] = {
	"idle": &"idle", "walk": &"walk", "work": &"work", "sit_work": &"work"
}

## The pieces of each model by name, read once.
static var _models: Dictionary[String, Dictionary] = {}

var _player: AnimationPlayer = null
var _mesh: MeshInstance3D = null
var _cycle: StringName = &"idle"
var _yaw: float = 0.0
var _is_placed: bool = false


## Builds the figure of [param record], replacing the one shown.
func show_record(record: Dictionary) -> void:
	_mesh = null
	for child: Node in get_children():
		child.queue_free()
	var scene := load(PersonLook.model_path(record)) as PackedScene
	var model := scene.instantiate() as Node3D
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var skin: Skin = _read_pieces(PersonLook.model_path(record), skeleton)
	_mesh = MeshInstance3D.new()
	_mesh.name = "Person"
	_mesh.mesh = PersonMesh.build(record, _pieces_of(PersonLook.model_path(record)))
	_mesh.skin = skin
	skeleton.add_child(_mesh)
	_mesh.skeleton = ^".."
	add_child(model)
	scale = Vector3.ONE * PersonLook.scale(record)
	_player = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for cycle: StringName in _player.get_animation_list():
		_player.get_animation(cycle).loop_mode = Animation.LOOP_LINEAR
	_player.playback_default_blend_time = BLEND
	_player.play(_cycle)
	# Two people side by side never move in step.
	_player.seek(float(hash(str(record)) % 1000) / 1000.0 * _player.current_animation_length)


## True once a figure is built.
func is_ready() -> bool:
	return _mesh != null


## The figure's mesh, or null.
func get_mesh() -> ArrayMesh:
	return _mesh.mesh as ArrayMesh if _mesh != null else null


## The cycle playing: &"idle", &"walk" or &"work".
func cycle() -> StringName:
	return _cycle


## Plays the movement of [param pose] (a [BodyFrames] pose).
func play(pose: String) -> void:
	var wanted: StringName = CYCLES.get(pose, &"idle")
	if wanted == _cycle:
		return
	_cycle = wanted
	if _player != null:
		_player.play(_cycle)


## Turns the figure to face [param way] (a world direction); at once the first time.
func face(way: Vector3) -> void:
	if Vector2(way.x, way.z).length_squared() < 0.000001:
		return
	_yaw = atan2(way.x, way.z)
	if not _is_placed:
		rotation.y = _yaw
		_is_placed = true


## Forgets where the figure faced, so that the next [method face] is at once.
func jump() -> void:
	_is_placed = false


func _process(delta: float) -> void:
	rotation.y = rotate_toward(rotation.y, _yaw, TURN_SPEED * delta)
	var sprite := get_parent() as StaffSprite3D
	if _player != null and sprite != null:
		_player.speed_scale = sprite.speed_scale


static func _pieces_of(path: String) -> Dictionary[String, ArrayMesh]:
	var out: Dictionary[String, ArrayMesh] = {}
	var kept: Dictionary = _models.get(path, {})
	out.assign(kept)
	return out


## Takes the piece meshes out of a fresh model (keeping them the first time); returns their skin.
static func _read_pieces(path: String, skeleton: Skeleton3D) -> Skin:
	var found: Dictionary[String, ArrayMesh] = {}
	var skin: Skin = null
	for child: Node in skeleton.get_children():
		var piece := child as MeshInstance3D
		if piece == null:
			continue
		found[String(piece.name)] = piece.mesh as ArrayMesh
		skin = piece.skin
		piece.free()
	if not _models.has(path):
		_models[path] = found
	return skin
