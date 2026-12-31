class_name OssarIntruder
extends Node3D
## One of the Ossar who come through the Ring to raid the base: walks out of the horizon, down the
## ramp and out at the blast door, at a pace of their own, and is then gone from the hall. The
## first of a party is a warden, the others acolytes. The figure is put together on another thread
## ([PersonJob]); with 3D people off ([PeopleStyle]) a mannequin ([Figure3D]) walks instead.
## Bible: docs/content/interface-reference.md section 7; portraits.md ("Other peoples")

const MANNEQUIN: PackedScene = preload("res://src/scenes/stations/actors/figure_3d.tscn")
## Metres a second: a march, faster than the staff's walk.
const SPEED: float = 1.7
## Radians a second.
const TURN_SPEED: float = 4.0
## Who comes, in the order they walk; more than these are all as the last.
const ROLES: Array[String] = ["warden", "acolyte", "acolyte"]

## Metres each walks to the left of the middle of the way, so those behind are seen too.
const SIDES: Array[float] = [0.0, -0.45, 0.45]

var _record: Dictionary = {}
var _side: float = 0.0
var _path := PackedVector3Array()
var _long: float = 0.0
var _walked: float = 0.0
var _seconds: float = 0.0
var _body: StaffBody3D = null
var _job: PersonJob = null
var _mannequin: Figure3D = null


## The appearance record of the intruder at [param index] of a party.
static func record_of(index: int) -> Dictionary:
	var role: String = ROLES[mini(index, ROLES.size() - 1)]
	return AlienLook.roll("ossar", role, "raider %d" % index)


## The intruder at [param index] of a party, at the start of [param path].
static func on_way(index: int, path: PackedVector3Array) -> OssarIntruder:
	var made := OssarIntruder.new()
	made.name = "OssarIntruder%d" % index
	made._record = OssarIntruder.record_of(index)
	made._side = SIDES[index % SIDES.size()]
	made._path = path
	made._long = FloorPaths3D.length(path)
	made._place(INF)
	return made


func _ready() -> void:
	PeopleStyle.follow(self)
	use_body(PeopleStyle.is_3d())


## Shows the 3D figure, or the mannequin.
func use_body(on: bool) -> void:
	if on == (_body != null) and (_body != null or _mannequin != null):
		return
	for old: Node in get_children():
		old.queue_free()
	_job = null
	_body = null
	_mannequin = null
	if on:
		_body = StaffBody3D.new()
		_body.name = "Body"
		add_child(_body)
		_body.play("walk")
		return
	_mannequin = MANNEQUIN.instantiate() as Figure3D
	_mannequin.set_kind(FigureSprite.Kind.INTRUDER)
	add_child(_mannequin)


## The 3D figure, or null with 3D people off.
func get_body() -> StaffBody3D:
	return _body


## Walks on for [param delta] seconds.
func advance(delta: float) -> void:
	_put_together()
	_seconds += delta
	_walked = minf(_walked + SPEED * delta, _long)
	_place(TURN_SPEED * delta)
	if _mannequin != null:
		_mannequin.set_pose(_seconds, true)


## Stands at [param at] instead of walking (reduced motion).
func stand(at: Vector3) -> void:
	_put_together()
	position = at
	if _body != null:
		_body.play("idle")


## True once they have left the hall.
func is_gone() -> bool:
	return _walked >= _long


## Asks for the figure until it is there; nobody is seen before.
func _put_together() -> void:
	if _body == null or _body.is_ready():
		return
	if _job == null:
		_job = PersonJob.start(_record, PersonLook.HALL)
	if _job != null and _job.is_done():
		_body.show_job(_job)
		_job = null


## Puts them where they have walked to, turned at most [param turn] toward the way ahead.
func _place(turn: float) -> void:
	var share: float = _walked / maxf(_long, 0.001)
	position = FloorPaths3D.along(_path, share)
	var way: Vector3 = FloorPaths3D.along(_path, minf(1.0, share + 0.02)) - position
	if Vector2(way.x, way.z).length() > 0.001:
		rotation.y = rotate_toward(rotation.y, atan2(way.x, way.z), minf(turn, PI))
	position += basis.x * _side
