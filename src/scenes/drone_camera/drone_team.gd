class_name DroneTeam
extends Node3D
## The expedition team in the Drone's picture: the people CAIRN sent to the world, each with
## their own figure (StaffSprite3D, as in the Gate hall), at DroneTeamPlaces. Each does what their
## profession and the mission ask for (DroneTeamTasks): guards, takes photos, digs up a sample,
## types on a laptop. The leader looks up and waves as the Drone comes, then works too; one person
## walks between two places. A medic tends the worst hurt; the other injured, and everybody of a
## team in trouble, stand and wait. The thermal camera shows them as warm as any living body.
## Bible: docs/content/location-record.md section 4 (Step 3, a team in the picture)

const NODE_NAME: StringName = &"Team"
## Walking speed (m/s), and seconds at work at each end of the walk.
const WALK_SPEED: float = 1.1
const WALK_REST: float = 4.5
## Seconds the leader looks up and waves before they work.
const GREET_SECONDS: float = 4.0

var _people: Array[PersonState] = []
var _sprites: Array[StaffSprite3D] = []
var _poses: Array[String] = []
var _facings: Array[Vector3] = []
## Who walks (an index into the sprites, -1 for nobody), between which two places.
var _walker: int = -1
## Whether the leader greets the Drone.
var _greets: bool = false
var _walk_from: Vector3 = Vector3.ZERO
var _walk_to: Vector3 = Vector3.ZERO
var _seconds: float = 0.0
## The thermal look of each sprite; empty while the thermal camera is off.
var _heat: Array[StandardMaterial3D] = []
## What each person's hands hold as the thermal camera last saw it.
var _cold: Array[Node3D] = []


## The people of the team out on [param world_id] in [param state], the leader first; empty with
## no team there.
static func people_at(state: GameState, world_id: StringName) -> Array[PersonState]:
	var people: Array[PersonState] = []
	var team: ExpeditionState = state.expeditions.at_world(world_id)
	if team == null:
		return people
	return TeamHealth.living(state, team) if team.is_out() else people


## True when the team on [param world_id] in [param state] is in trouble (it waits by the Ring).
static func is_waiting(state: GameState, world_id: StringName) -> bool:
	var team: ExpeditionState = state.expeditions.at_world(world_id)
	return team != null and team.mode == ExpeditionState.Mode.MISSING


## Returns the node of [param people] in the set of [param spec], or null with nobody. With
## [param waiting] nobody works or walks. [param trip] is the expedition they are on, which says
## what the mission is for (null: nothing special).
static func create(
	spec: DroneSetSpec, people: Array[PersonState], waiting: bool, trip: ExpeditionState = null
) -> DroneTeam:
	if spec == null or people.is_empty():
		return null
	var team := DroneTeam.new()
	team.name = NODE_NAME
	var tasks: Array[StringName] = _tasks(spec, people, waiting, trip)
	var places: Array[Vector3] = DroneTeamPlaces.of(spec, people.size())
	var carer: int = -1 if waiting else DroneTeamTasks.carer_of(people)
	var patient: int = DroneTeamTasks.patient_of(people)
	if carer >= 0:
		places[carer] = DroneTeamFacing.beside(spec, places, patient)
	for index: int in people.size():
		var facing: Vector3 = DroneTeamFacing.of(spec, places, index, tasks[index])
		if index == carer:
			facing = places[patient] - places[carer]
		team._add(people[index], places[index], String(tasks[index]), facing)
	team._greets = not waiting and DroneTeamTasks.ON_FOOT.has(tasks[0])
	team._send_walker(spec, places, DroneTeamTasks.walker_of(tasks))
	return team


static func _tasks(
	spec: DroneSetSpec, people: Array[PersonState], waiting: bool, trip: ExpeditionState
) -> Array[StringName]:
	if waiting:
		var tasks: Array[StringName] = []
		tasks.resize(people.size())
		tasks.fill(DroneTeamTasks.WAIT)
		return tasks
	if trip == null:
		return DroneTeamTasks.deal(people, ExpeditionState.Purpose.NONE, spec.seed_value)
	# Another trip, or another day of this one, finds them at something else.
	var visit: int = trip.number * 101 + trip.day_results.size()
	return DroneTeamTasks.deal(people, trip.purpose, hash([spec.seed_value, visit]))


## The people's sprites, the leader's first.
func sprites() -> Array[StaffSprite3D]:
	return _sprites


## Shows the people as the thermal camera does (bodies of one heat), or as they are.
func set_thermal(on: bool) -> void:
	_heat.clear()
	_cold.clear()
	for sprite: StaffSprite3D in _sprites:
		sprite.set_cover(null)
		if on:
			var body: StandardMaterial3D = _body_heat()
			_heat.append(body)
			sprite.set_cover(body)
		elif sprite.get_body() != null:
			DroneThermal.set_on(sprite.get_body().things(), false)
	_refresh_heat()


## Moves the team [param seconds] on (what _process does each frame); tests call it directly.
func advance(seconds: float) -> void:
	_seconds += seconds
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	for index: int in _sprites.size():
		if index == _walker:
			_walk(camera)
		elif camera != null:
			var facing: Vector3 = _facings[index]
			var is_greeting: bool = index == 0 and _greets and _seconds < GREET_SECONDS
			if is_greeting or (index == 0 and _poses[0] == String(DroneTeamTasks.WAIT)):
				facing = camera.global_position - _sprites[index].global_position
			var pose: String = String(PersonField.GREET) if is_greeting else _poses[index]
			_sprites[index].face_motion(facing, camera, pose)
	_refresh_heat()


## Asks for the people's pictures only now: a sprite freed outside the tree would stay in line.
func _ready() -> void:
	for index: int in _people.size():
		_sprites[index].show_person(_people[index].id, _people[index].appearance)


func _process(delta: float) -> void:
	advance(delta)


func _add(person: PersonState, place: Vector3, pose: String, facing: Vector3) -> void:
	var sprite: StaffSprite3D = PeopleStyle.new_person()
	sprite.name = "Staff_%s" % person.id
	sprite.position = place
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(sprite)
	sprite.set_pose(pose, "front")
	_people.append(person)
	_sprites.append(sprite)
	_poses.append(pose)
	_facings.append(facing)


## Lets the person at [param index] (-1: nobody) walk from their place to a clear one and back.
func _send_walker(spec: DroneSetSpec, places: Array[Vector3], index: int) -> void:
	if index < 0:
		return
	var end: Vector3 = DroneTeamPlaces.stroll(spec, places, places[index])
	if end == places[index]:
		return
	_walker = index
	_walk_from = places[index]
	_walk_to = end


## Puts the walker where they are by now: there, their task for a while, back, and again.
func _walk(camera: Camera3D) -> void:
	var sprite: StaffSprite3D = _sprites[_walker]
	var leg: float = _walk_from.distance_to(_walk_to) / WALK_SPEED + WALK_REST
	var turn: float = fmod(_seconds, leg * 2.0)
	var is_back: bool = turn >= leg
	var from: Vector3 = _walk_to if is_back else _walk_from
	var to: Vector3 = _walk_from if is_back else _walk_to
	var share: float = fmod(turn, leg) / (leg - WALK_REST)
	sprite.position = from.lerp(to, minf(share, 1.0))
	if share < 1.0:
		sprite.face_motion(to - from, camera, "walk")
	else:
		sprite.face_motion(_facings[_walker], camera, _poses[_walker])


## Gives each body's heat the outline of the frame it shows now, and keeps what they hold cold.
func _refresh_heat() -> void:
	_cold.resize(_heat.size())
	for index: int in _heat.size():
		var sprite: StaffSprite3D = _sprites[index]
		var is_drawn: bool = sprite.get_body() == null
		if not is_drawn and sprite.get_body().things() != _cold[index]:
			_cold[index] = sprite.get_body().things()
			DroneThermal.set_on(_cold[index], true)
		_heat[index].billboard_mode = (
			BaseMaterial3D.BILLBOARD_FIXED_Y if is_drawn else BaseMaterial3D.BILLBOARD_DISABLED
		)
		if is_drawn and sprite.is_ready():
			_heat[index].albedo_texture = sprite.sprite_frames.get_frame_texture(
				sprite.animation, sprite.frame
			)


## A body as the thermal camera shows it: black but for its own heat, cut to the picture's
## outline of a drawn person (_refresh_heat).
static func _body_heat() -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = Color.BLACK
	made.emission_enabled = true
	made.emission = Color.from_hsv(
		0.0, 0.0, DroneThermal.heat_of_kind(DroneHeatLayer.PERSON) * 0.86
	)
	made.disable_fog = true
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	made.alpha_scissor_threshold = 0.5
	return made
