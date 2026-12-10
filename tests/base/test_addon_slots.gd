## Addon slots (owner playtest 2026-12-10): 1, 2 or 3 by room size, none in halls; a room with
## every slot used refuses another slot-using installation with &"slots_full"; Gate Room
## equipment and installations with uses_slot false take none; the room panel shows the slots.
## Bible: docs/content/m4c-incursions.md section 6
extends GdUnitTestSuite

var _state: GameState
var _simulation: Simulation


func before_test() -> void:
	TranslationServer.set_locale("en")
	_state = ClassicStart.new_game(4, Registry.balance())
	_simulation = GameSetup.build_new(_state, GameDefs.from_registry(Registry)).value
	_state.budget.funds_k = 100000


func _def(id: StringName, uses_slot: bool = true) -> InstallationDef:
	var def := InstallationDef.new()
	def.id = id
	def.name_key = &"X"
	def.hosts = [&"room_power_plant"]
	def.cost_k = 10
	def.build_ticks = 10
	def.uses_slot = uses_slot
	_state.installation_defs[id] = def
	return def


func _plant() -> RoomState:
	for room: RoomState in _state.base.rooms:
		if room.def_id == &"room_power_plant":
			return room
	return null


func test_slot_count_by_room_size() -> void:
	var expected: Dictionary[StringName, int] = {
		&"room_quarters": 1,
		&"room_security_post": 1,
		&"room_research_lab": 2,
		&"room_bio_lab": 2,
		&"room_workshop": 3,
		&"room_power_plant": 3,
		&"room_gate": 3,
		&"room_corridor": 0,
		&"room_lift": 0,
		&"room_stairs": 0,
	}
	for id: StringName in expected:
		(
			assert_int(AddonSlots.count(_state.room_defs[id]))
			. override_failure_message(String(id))
			. is_equal(expected[id])
		)


func test_full_slots_refuse_another_but_not_slotless_ones() -> void:
	var plant: RoomState = _plant()
	for id: StringName in [&"addon_a", &"addon_b", &"addon_c"]:
		_def(id)
		var result: CommandResult = ConstructionFixture.run(
			_state, InstallCommand.create(plant.id, id)
		)
		assert_bool(result.is_ok).is_true()
	_def(&"addon_d")
	_def(&"addon_free", false)
	var refused: CommandResult = InstallCommand.create(plant.id, &"addon_d").validate(_state)
	assert_str(String(refused.error_code)).is_equal("slots_full")
	assert_bool(InstallCommand.create(plant.id, &"addon_free").validate(_state).is_ok).is_true()
	assert_str(InstallList.slots_text(_state, plant)).is_equal("ADDON SLOTS 3/3")


func test_gate_room_equipment_takes_no_slot() -> void:
	for id: StringName in [
		&"installation_shutter",
		&"installation_moth_rack",
		&"installation_drone_sensor",
		&"installation_drone_sampler",
		&"installation_drone_long_range",
		&"installation_drone_spectrometer",
	]:
		var def: InstallationDef = _state.installation_defs[id]
		assert_bool(def.uses_slot).override_failure_message(String(id)).is_false()
	var sentry: InstallationDef = _state.installation_defs[&"installation_sentry_gun"]
	assert_bool(sentry.uses_slot).is_true()
