## Tests for the expedition team in the Drone's picture: a team out on the world is found, whoever
## is there gets a clear, dry place the photo shows, the set stays the same, and the thermal camera
## shows them hot.
## Bible: docs/content/location-record.md section 4 (Step 3, a team in the picture)
extends GdUnitTestSuite

const WORLDS: Array[String] = [
	"sill", "milestone", "glassfield", "bellworks", "lantern", "shrine", "crown", "threshold"
]
const WORLD: StringName = &"team_test"


func _specs() -> Array[DroneSetSpec]:
	var specs: Array[DroneSetSpec] = []
	for file: String in WORLDS:
		var def: WorldDef = load("res://data/gate/worlds/%s.tres" % file) as WorldDef
		specs.append(DroneSetBuilder.build(WorldFacts.from_def(def)))
	for index: int in 20:
		specs.append(
			DroneSetBuilder.build(WorldFactRules.derive(StringName("pw_%d" % index), false))
		)
	return specs


func _state(mode: ExpeditionState.Mode = ExpeditionState.Mode.AWAY) -> GameState:
	var state := GameState.new()
	for index: int in 3:
		var person := PersonState.new()
		person.id = StringName("person_%d" % index)
		var rng := RandomNumberGenerator.new()
		rng.seed = index + 1
		person.appearance = AppearanceRules.roll(rng, AppearanceRules.DEFAULT_FIELD)
		state.staff.people.append(person)
	var team: ExpeditionState = state.expeditions.free_slot()
	team.mode = mode
	team.world_id = WORLD
	team.leader_id = &"person_2"
	team.members = [&"person_0", &"person_1"]
	return state


func _team(state: GameState) -> DroneTeam:
	var facts := WorldFacts.new()
	facts.world_id = WORLD
	return DroneTeam.create(
		DroneSetBuilder.build(facts),
		DroneTeam.people_at(state, WORLD),
		DroneTeam.is_waiting(state, WORLD)
	)


func test_the_people_of_the_team_there() -> void:
	var state: GameState = _state()
	var ids: Array[StringName] = []
	for person: PersonState in DroneTeam.people_at(state, WORLD):
		ids.append(person.id)
	assert_array(ids).is_equal([&"person_2", &"person_0", &"person_1"])
	assert_array(DroneTeam.people_at(state, &"elsewhere")).is_empty()
	state.expeditions.at_world(WORLD).clear()
	assert_object(_team(state)).is_null()


## On every world each of five people is on the ground or the Ring's deck, dry, apart from the
## others and in front of the Drone's photo; twice the same.
func test_everybody_has_a_place() -> void:
	for spec: DroneSetSpec in _specs():
		var before: Array = spec.to_array()
		var places: Array[Vector3] = DroneTeamPlaces.of(spec, ExpeditionState.MAX_TEAM)
		assert_array(DroneTeamPlaces.of(spec, ExpeditionState.MAX_TEAM)).is_equal(places)
		assert_bool(before == spec.to_array()).is_true()
		var deck: DronePropSpec = DroneTeamPlaces.deck_of(spec)
		for index: int in places.size():
			var place: Vector3 = places[index]
			var ahead: Vector3 = place - spec.camera_position
			ahead.y = 0.0
			(
				assert_float(ahead.angle_to(DroneScatter.forward(spec)))
				. override_failure_message("%s: %d is out of view" % [spec.world_id, index])
				. is_less(DroneTeamPlaces.VIEW_HALF + 0.01)
			)
			if deck == null:
				var ground: float = spec.ground_height(place.x, place.z)
				assert_float(place.y).is_equal_approx(ground, 0.001)
			else:
				assert_bool(DroneTeamPlaces.is_on_deck(deck, place)).is_true()
			if spec.water != null:
				assert_float(spec.water.edge(Vector2(place.x, place.z))).is_less(0.0)
			for other: int in index:
				assert_float(places[other].distance_to(place)).is_greater(0.9)


## The leader and two others stand in the set under their own pictures; one of the others walks
## off and comes back.
func test_the_team_in_the_set() -> void:
	var team: DroneTeam = auto_free(_team(_state()))
	assert_int(team.sprites().size()).is_equal(3)
	add_child(team)
	assert_str(String(team.sprites()[0].person_id)).is_equal("person_2")
	var before: Array[Vector3] = _positions(team)
	team.advance(1.0)
	var after: Array[Vector3] = _positions(team)
	assert_vector(after[0]).is_equal(before[0])
	assert_array(after).is_not_equal(before)
	var leg: float = DroneTeamPlaces.STROLL / DroneTeam.WALK_SPEED + DroneTeam.WALK_REST
	team.advance(leg * 2.0 - 1.1)
	assert_vector(_positions(team)[1]).is_equal_approx(before[1], Vector3.ONE * 0.1)


## A team in trouble waits: nobody walks.
func test_a_team_in_trouble_waits() -> void:
	var team: DroneTeam = auto_free(_team(_state(ExpeditionState.Mode.MISSING)))
	var before: Array[Vector3] = _positions(team)
	team.advance(1.0)
	assert_array(_positions(team)).is_equal(before)


## Thermal gives every body its heat, and off takes it away.
func test_the_thermal_camera_shows_them() -> void:
	var team: DroneTeam = _team(_state())
	var root: Node3D = auto_free(Node3D.new())
	add_child(root)
	root.add_child(team)
	while StaffSprite3D.pending() > 0:
		StaffSprite3D.build_next()
	var person: MeshInstance3D = team.sprites()[0].find_child("Person", true, false)
	DroneThermal.set_on(root, true)
	assert_bool((person.material_override as StandardMaterial3D).emission_enabled).is_true()
	DroneThermal.set_on(root, false)
	assert_object(person.material_override).is_null()


## The heat of drawn people is cut to the outline of their picture.
func test_the_thermal_camera_shows_drawn_people() -> void:
	Settings.set_value(&"display", PeopleStyle.SETTING, false)
	var team: DroneTeam = _team(_state())
	var root: Node3D = auto_free(Node3D.new())
	add_child(root)
	root.add_child(team)
	while StaffSprite3D.pending() > 0:
		StaffSprite3D.build_next()
	DroneThermal.set_on(root, true)
	for sprite: StaffSprite3D in team.sprites():
		var body := sprite.material_override as StandardMaterial3D
		assert_bool(body.emission_enabled).is_true()
		assert_object(body.albedo_texture).is_not_null()
	DroneThermal.set_on(root, false)
	for sprite: StaffSprite3D in team.sprites():
		assert_object(sprite.material_override).is_null()
	Settings.set_value(&"display", PeopleStyle.SETTING, true)


func _positions(team: DroneTeam) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for sprite: StaffSprite3D in team.sprites():
		found.append(sprite.position)
	return found
