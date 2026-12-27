## Tests for the Drone advice and its manual (owner, 2026-12-24): the second team home says once
## that going in blind is dangerous, after its finds when it has any, unless the Drone is known or
## on its way; the Drone's research hands over the manual, and older games get it the next day.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home), location-record.md
## section 4 (Step 2)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const STILLWATER: StringName = &"world_stillwater"
const RESEARCH: StringName = DroneRules.SURVEY_RESEARCH

var _state: GameState
var _locale: String = ""


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = ClassicStart.new_game(5, defs.balance)
	GameSetup.build_new(_state, defs)
	Fixture.add_soldiers(_state)
	_remove_bay()
	_state.flags[ScriptedTrip.DONE_FLAG] = true
	_state.events.drain()


func after_test() -> void:
	TranslationServer.set_locale(_locale)


## A trip to [param world] led by [param role] comes home after quiet days; returns its page.
func _trip(role: StringName, world: StringName = STILLWATER, target: StringName = &"") -> TripPage:
	var purpose: ExpeditionState.Purpose = PurposeRules.BY_ROLE[role]
	var plan: ExpeditionState = _state.expeditions.free_slot()
	_state.expeditions.acting = plan
	plan.depart(Fixture.team(_state, role, target), world, purpose, _state.clock.tick)
	plan.number = _state.expeditions.take_number()
	var page: TripPage = TripPages.open(_state, plan)
	while plan.day_results.size() < plan.days() - 1:
		plan.day_results.append(ExpeditionState.DAY_OK)
	_state.clock.tick += plan.days() * TimeMath.TICKS_PER_DAY
	var system := ExpeditionSystem.new()
	system.resolve_day = func(_s: GameState, _d: int, _r: RandomNumberGenerator) -> String:
		return ExpeditionState.DAY_OK
	system.tick(_state)
	assert_bool(page.is_open()).is_false()
	return page


func _end_call() -> void:
	ConversationRules.finish(_state, false)
	RingControl.close(_state.gate)
	_state.gate.clear_incoming()


## The classic start has a Drone bay already; these games have not.
func _remove_bay() -> void:
	for room: RoomState in _state.base.rooms:
		var bay: InstallationState = InstallationRules.find(room.installations, DroneRules.BAY_DEF)
		if bay != null:
			room.installations.erase(bay)


func _call() -> String:
	var active: ActiveConversation = _state.conversations.active
	return "" if active == null else String(active.conversation)


func _run_research(room_id: StringName) -> void:
	_state.research.ensure_bench(room_id).active = RESEARCH


func test_a_team_with_finds_names_them_and_then_advises() -> void:
	var page: TripPage = _trip(StartingStaff.ANALYST)
	assert_str(_call()).is_equal(String(DroneAdvice.WITH_FINDS))
	assert_int(_state.conversations.active.trip).is_equal(page.number)
	assert_str(TeamContactRules.leader_name(_state)).is_equal(str(page.people[0]["name"]))
	var def: ConversationDef = ConversationRules.active_def(_state)
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		var words: String = ConversationText.text(_state, def.node(&"l2"))
		for find: Dictionary in TripFinds.important(page.brought):
			assert_str(words).contains(DebriefFinds.title(find, STILLWATER, _state))
		for line: StringName in [&"l1", &"l3", &"l4", &"l5"]:
			assert_str(ConversationText.text(_state, def.node(line))).not_contains("CONV_")


func test_a_team_without_finds_advises_alone() -> void:
	_trip(StartingStaff.SCIENTIST)
	assert_str(_call()).is_equal(String(DroneAdvice.PLAIN))
	assert_bool(FindCall.is_call(DroneAdvice.PLAIN)).is_true()


func test_the_advice_is_given_once() -> void:
	_trip(StartingStaff.SCIENTIST)
	_end_call()
	_trip(StartingStaff.SCIENTIST)
	assert_str(_call()).is_empty()


func test_no_advice_before_the_first_trip_is_home() -> void:
	_state.flags.erase(ScriptedTrip.DONE_FLAG)
	_trip(StartingStaff.SCIENTIST)
	assert_str(_call()).is_empty()
	assert_bool(_state.flags.has(DroneAdvice.GIVEN_FLAG)).is_false()


func test_no_advice_when_the_drone_is_known() -> void:
	_state.research.done.append(RESEARCH)
	_trip(StartingStaff.ANALYST)
	assert_str(_call()).is_equal("conv_find_paper")


func test_no_advice_while_the_drone_is_being_researched() -> void:
	_run_research(&"any_room")
	_trip(StartingStaff.SCIENTIST)
	assert_str(_call()).is_empty()


func test_no_advice_while_the_drone_waits_in_a_queue() -> void:
	_state.research.ensure_bench(&"any_room").queue.append(RESEARCH)
	_trip(StartingStaff.SCIENTIST)
	assert_str(_call()).is_empty()


func test_the_research_hands_over_the_manual() -> void:
	var def: ResearchDef = _state.research_defs[RESEARCH]
	_run_research(&"any_room")
	ResearchSystem.finish(_state, def, &"any_room")
	assert_bool(_state.archive.has_document(DroneAdvice.MANUAL)).is_true()
	assert_bool(_state.archive.is_read(DroneAdvice.MANUAL)).is_false()
	ResearchSystem.new().on_day(_state)
	assert_int(_state.archive.received.count(DroneAdvice.MANUAL)).is_equal(1)


func test_a_game_with_the_drone_already_gets_the_manual() -> void:
	ResearchSystem.new().on_day(_state)
	assert_bool(_state.archive.has_document(DroneAdvice.MANUAL)).is_false()
	_state.research.done.append(RESEARCH)
	ResearchSystem.new().on_day(_state)
	assert_bool(_state.archive.has_document(DroneAdvice.MANUAL)).is_true()


## The manual names the places and keys the player will look for, as the game writes them.
func test_the_manual_uses_the_names_on_screen() -> void:
	var def: DocumentDef = Registry.get_def(DroneAdvice.MANUAL) as DocumentDef
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		var body: String = tr(def.body_key)
		for key: StringName in [
			&"ROOM_GATE_NAME",
			&"INSTALLATION_MOTH_RACK_NAME",
			&"PORTAL_BAY_DRONE",
			&"ROOM_WORKSHOP_NAME"
		]:
			assert_str(body).contains(tr(key))


## Owner, 2026-12-27: the Drone comes built, with nothing to install; only a lost one is rebuilt.
func test_the_research_brings_the_bay_with_the_drone_in_it() -> void:
	var gate: RoomState = BaseSpots.gate_room(_state.base)
	gate.installations.clear()
	assert_bool(DroneRules.has_bay(_state)).is_false()
	ResearchSystem.finish(_state, _state.research_defs[RESEARCH], &"any_room")
	assert_bool(DroneRules.has_bay(_state)).is_true()
	assert_int(DroneRules.owned(_state)).is_equal(1)
	assert_int(gate.installations.size()).is_equal(1)
	(
		assert_array(
			InstallList.fitting(_state, gate).map(
				func(d: InstallationDef) -> StringName: return d.id
			)
		)
		. not_contains([DroneRules.BAY_DEF])
	)
	var remove := RemoveInstallationCommand.create(gate.id, DroneRules.BAY_DEF)
	assert_str(String(remove.validate(_state).error_code)).is_equal("fixed_installation")
	assert_str(String(OrderDroneCommand.new().validate(_state).error_code)).is_equal("bay_full")


## An older save with the research done, its bay missing or half built, has it built.
func test_an_older_game_gets_the_bay_it_had_not_built() -> void:
	var gate: RoomState = BaseSpots.gate_room(_state.base)
	gate.installations.clear()
	assert_bool(InstallationRules.fit_built(_state, DroneRules.BAY_DEF)).is_true()
	gate.installations[0].build_ticks_left = 300
	assert_bool(DroneRules.has_bay(_state)).is_false()
	assert_bool(InstallationRules.fit_built(_state, DroneRules.BAY_DEF)).is_true()
	assert_bool(DroneRules.has_bay(_state)).is_true()
	assert_int(gate.installations.size()).is_equal(1)
	assert_bool(InstallationRules.fit_built(_state, DroneRules.BAY_DEF)).is_false()
