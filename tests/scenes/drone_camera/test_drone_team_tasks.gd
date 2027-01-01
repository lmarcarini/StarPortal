## Tests for what each person of an expedition team does in the Drone's picture: work that fits
## their profession and the mission, room for what stands on the ground, a medic for the hurt.
## Bible: docs/content/location-record.md section 4 (A team in the picture)
extends GdUnitTestSuite

const CREW: Array[StringName] = [
	StartingStaff.ANALYST,
	StartingStaff.SOLDIER,
	StartingStaff.SCIENTIST,
	StartingStaff.ENGINEER,
	StartingStaff.MEDIC,
]
const WORLDS: Array[String] = ["sill", "lantern", "glassfield", "harbour"]


func _people(roles: Array[StringName]) -> Array[PersonState]:
	var people: Array[PersonState] = []
	for index: int in roles.size():
		var person := PersonState.new()
		person.id = StringName("person_%d" % index)
		person.role = roles[index]
		person.appearance = AppearanceRules.roll(
			RandomNumberGenerator.new(), AppearanceRules.DEFAULT_FIELD
		)
		people.append(person)
	return people


func _spec(world: String) -> DroneSetSpec:
	var def: WorldDef = load("res://data/gate/worlds/%s.tres" % world) as WorldDef
	return DroneSetBuilder.build(WorldFacts.from_def(def))


## Every task is of the person's profession or of the mission; a soldier guards, no two do the
## same and the leader stays on their feet, whatever the seed.
func test_tasks_fit_the_profession_and_the_mission() -> void:
	var people: Array[PersonState] = _people(CREW)
	for purpose: ExpeditionState.Purpose in DroneTeamTasks.BY_PURPOSE:
		for seed_value: int in 20:
			var tasks: Array[StringName] = DroneTeamTasks.deal(people, purpose, seed_value)
			assert_array(DroneTeamTasks.deal(people, purpose, seed_value)).is_equal(tasks)
			assert_bool(DroneTeamTasks.ON_FOOT.has(tasks[0])).is_true()
			assert_str(String(tasks[1])).is_equal("guard")
			var mission: Array = DroneTeamTasks.BY_PURPOSE[purpose]
			for index: int in range(2, tasks.size()):
				var own: Array = DroneTeamTasks.BY_ROLE[CREW[index]]
				var fits: bool = own.has(tasks[index]) or mission.has(tasks[index])
				assert_bool(fits or DroneTeamTasks.ANYBODY.has(tasks[index])).is_true()
				assert_int(tasks.count(tasks[index])).is_equal(1)


## Nobody is left typing on a computer that is not there.
func test_nobody_works_at_nothing() -> void:
	for seed_value: int in 30:
		for task: StringName in DroneTeamTasks.deal(
			_people(CREW), ExpeditionState.Purpose.SURVEY, seed_value
		):
			assert_bool(PersonField.has(task)).is_true()


func test_a_medic_tends_the_worst_hurt() -> void:
	var people: Array[PersonState] = _people(CREW)
	people[1].injury = PersonState.Injury.LIGHT
	people[2].injury = PersonState.Injury.CRITICAL
	var tasks: Array[StringName] = DroneTeamTasks.deal(people, ExpeditionState.Purpose.SURVEY, 1)
	assert_str(String(tasks[4])).is_equal(String(DroneTeamTasks.TEND))
	assert_str(String(tasks[2])).is_equal(String(DroneTeamTasks.SIT))
	assert_str(String(tasks[1])).is_equal(String(DroneTeamTasks.WAIT))
	var team: DroneTeam = auto_free(DroneTeam.create(_spec("sill"), people, false))
	var apart: float = team.sprites()[4].position.distance_to(team.sprites()[2].position)
	assert_float(apart).is_between(0.9, 1.5)
	people[4].injury = PersonState.Injury.LIGHT
	tasks = DroneTeamTasks.deal(people, ExpeditionState.Purpose.SURVEY, 1)
	assert_str(String(tasks[2])).is_equal(String(DroneTeamTasks.WAIT))


## What stands on the ground stands clear of water and props, and on the deck where there is one.
func test_there_is_room_for_the_things_on_the_ground() -> void:
	for world: String in WORLDS:
		var spec: DroneSetSpec = _spec(world)
		var places: Array[Vector3] = DroneTeamPlaces.of(spec, CREW.size())
		for index: int in places.size():
			var way: Vector3 = DroneTeamFacing.of(spec, places, index, PersonField.LAPTOP)
			assert_float(way.length()).is_equal_approx(1.0, 0.001)
			var ahead: Vector3 = places[index] + way * DroneTeamFacing.AHEAD
			(
				assert_float(DroneTeamPlaces.trouble(spec, ahead))
				. override_failure_message("%s: no room ahead of %d" % [world, index])
				. is_less(20.0)
			)


## Each movement is in both models and comes with its things; the next one puts them away.
func test_a_person_holds_what_the_movement_needs() -> void:
	for sex: String in AppearanceRules.SEXES:
		var record: Dictionary = _people([StartingStaff.ANALYST])[0].appearance
		record["sex"] = sex
		var body: StaffBody3D = auto_free(StaffBody3D.new())
		add_child(body)
		body.show_record(record)
		var player := body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for move: StringName in PersonField.MOVES:
			body.play(String(move))
			assert_str(player.current_animation).is_equal(String(PersonField.named(move)))
			var is_bare: bool = move == PersonField.LOOK or move == PersonField.GREET
			assert_bool(body.things() == null).is_equal(is_bare)
		body.play("idle")
		assert_object(body.things()).is_null()


## The camera is at the photographer's eyes, in both hands.
func test_the_hands_are_on_the_camera() -> void:
	var body: StaffBody3D = auto_free(StaffBody3D.new())
	add_child(body)
	body.show_record(_people([StartingStaff.ANALYST])[0].appearance)
	body.play("photo")
	var player := body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	player.play(PersonField.named(PersonField.PHOTO), 0.0)
	player.seek(0.5, true)
	var skeleton := body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var camera: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone("prop")).origin
	assert_float(camera.y).is_between(1.4, 1.8)
	for hand: String in ["hand.L", "hand.R"]:
		var wrist: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone(hand)).origin
		assert_float(wrist.distance_to(camera)).is_less(0.2)


## The leader waves as the Drone comes, and then works.
func test_the_leader_greets_the_drone() -> void:
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.make_current()
	var team: DroneTeam = auto_free(DroneTeam.create(_spec("sill"), _people(CREW), false))
	add_child(team)
	while StaffSprite3D.pending() > 0:
		StaffSprite3D.build_next()
	team.advance(0.1)
	var leader: StaffBody3D = team.sprites()[0].get_body()
	assert_str(String(leader.cycle())).is_equal("greet")
	team.advance(DroneTeam.GREET_SECONDS)
	assert_bool(DroneTeamTasks.ON_FOOT.has(leader.cycle())).is_true()
