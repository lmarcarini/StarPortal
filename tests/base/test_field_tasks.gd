## What a project asks the player to do in the field before it starts: each task's count, the Lab's
## lines, and what the projects then give (the Gear rack, Ring breaching).
## Bible: docs/content/research-and-progression.md section 10 ("Something to do first")
extends GdUnitTestSuite

const BURIED: StringName = &"world_barrow"
const ASKS: Dictionary[StringName, StringName] = {
	&"gauge_scale": FieldTasks.COLLAPSES,
	&"gear_rack": FieldTasks.HARSH_TRIPS,
	&"expedition_training": FieldTasks.CLEAN_TRIPS,
	&"moth_mk2": FieldTasks.ANIMAL_WORLDS,
	&"xenolinguistics": FieldTasks.ALIEN_PAPERS,
	&"ring_breaching": FieldTasks.RUINED_WORLDS,
}

var _state: GameState


func before_test() -> void:
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = GameState.new_game(20_261_224, defs.balance)
	assert_bool(GameSetup.build(_state, defs).is_ok).is_true()


func _trip(world_id: StringName, outcome: String = "success", hurt: bool = false) -> void:
	var page := TripPage.new()
	page.world_id = world_id
	page.outcome = outcome
	if hurt:
		page.injuries[&"someone"] = 1
	_state.expeditions.trips.append(page)


func _dial(world_id: StringName) -> void:
	var origin: int = _state.galaxy.home().origin_glyph
	var address: GateAddress = _state.galaxy.address_of(world_id, origin)
	RingControl.start_dial(_state.gate, address, 0.0, _state.clock.tick)
	GateSystem.new()._resolve(_state, _state.clock.tick)


func _shows(project: StringName) -> bool:
	return ResearchRules.visible_projects(_state).has(_state.research_defs[project])


func test_each_project_asks_for_its_task() -> void:
	for id: StringName in ASKS:
		var def: ResearchDef = _state.research_defs[id]
		var asked: FieldTaskCondition = def.requires[0] as FieldTaskCondition
		assert_str(String(asked.task)).is_equal(String(ASKS[id]))
		assert_str(LabText.task_count(_state, def)).is_equal("0/%d" % asked.amount)
		assert_str(LabText.task(_state, def)).contains(str(asked.amount)).not_contains("COND_")


func test_only_trips_with_their_work_done_count() -> void:
	_trip(&"world_sill")
	_trip(&"world_sill", "success", true)
	_trip(&"world_sill", "early")
	_trip(&"world_ford")
	assert_int(FieldTasks.count(_state, FieldTasks.HARSH_TRIPS)).is_equal(2)
	assert_int(FieldTasks.count(_state, FieldTasks.CLEAN_TRIPS)).is_equal(2)


func test_a_ruined_world_counts_once() -> void:
	for world_id: StringName in [&"world_vigil", &"world_vigil", &"world_bellworks", &"world_ford"]:
		_trip(world_id)
	_trip(&"world_distaff", "failed")
	assert_int(FieldTasks.count(_state, FieldTasks.RUINED_WORLDS)).is_equal(2)


func test_drone_photos_count_where_animals_show() -> void:
	for world_id: StringName in [&"world_ford", &"world_hearth", &"world_sill"]:
		_state.worlds.horizon_records[world_id] = true
	assert_int(FieldTasks.count(_state, FieldTasks.ANIMAL_WORLDS)).is_equal(2)


func test_old_human_writing_is_not_alien() -> void:
	for id: StringName in [&"doc_lintel_rubbing", &"doc_mark_mire", &"doc_writing_vigil"]:
		DeliverDocumentCommand.deliver(_state, id)
	assert_int(FieldTasks.count(_state, FieldTasks.ALIEN_PAPERS)).is_equal(2)


func test_a_project_already_paid_for_goes_on() -> void:
	var def: ResearchDef = _state.research_defs[&"moth_mk2"]
	assert_object(ResearchRules.first_failing(_state, def)).is_not_null()
	_state.research.paid[def.id] = 1
	assert_object(ResearchRules.first_failing(_state, def)).is_null()


func test_the_first_buried_ring_shows_ring_breaching() -> void:
	assert_bool(_shows(&"ring_breaching")).is_false()
	_dial(BURIED)
	assert_int(_state.gate.dial_log[-1].outcome).is_equal(DialOutcome.Kind.BLOCKED)
	_dial(BURIED)
	assert_int(FieldTasks.count(_state, FieldTasks.BURIED_RINGS)).is_equal(1)
	assert_bool(_shows(&"ring_breaching")).is_true()


func test_any_other_buried_ring_shows_it_too() -> void:
	for world: WorldRecord in _state.galaxy.all_worlds():
		if world.ring_status == WorldDef.RingStatus.BURIED and world.id != BURIED:
			_dial(world.id)
			break
	assert_bool(_shows(&"ring_breaching")).is_true()


func test_ring_breaching_opens_buried_rings_and_no_shielded_ones() -> void:
	var breaching: ResearchDef = _state.research_defs[&"ring_breaching"]
	StoryRules.apply_all(_state, breaching.effects, breaching.id)
	_dial(BURIED)
	assert_int(_state.gate.dial_log[-1].outcome).is_equal(DialOutcome.Kind.LOCK)
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.LOCKED)
	_state.galaxy.get_world(BURIED).ring_status = WorldDef.RingStatus.SHIELDED
	var address: GateAddress = _state.gate.current_address
	var answer: Dictionary = DialResolver.resolve(address, _state.galaxy, true)
	assert_int(answer["outcome"]).is_equal(DialOutcome.Kind.BLOCKED)
