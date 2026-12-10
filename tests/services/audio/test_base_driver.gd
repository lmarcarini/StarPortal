## Tests for the base sounds (M17-04): the snapshot diff, the driver on real commands, the bank.
## Design: docs/content/m17-sound.md section 4 (Base and power).
extends GdUnitTestSuite

var _audio: AudioService = null
var _state: GameState = null
var _driver: BaseAudioDriver = null


func before_test() -> void:
	_audio = AudioService.new()
	_audio.follow_sim_clock = false
	add_child(_audio)
	_state = ConstructionFixture.state()
	_driver = _audio.drivers[2] as BaseAudioDriver
	_audio.bind_simulation(Simulation.new(_state))
	_driver._process(0.016)


func after_test() -> void:
	_audio.bind_simulation(null)
	_audio.free()
	_audio = null


func _switch(room: StringName, on: bool) -> void:
	assert_bool(ConstructionFixture.run(_state, SwitchRoomCommand.create(room, on)).is_ok).is_true()
	_driver._process(0.016)


func _plant() -> StringName:
	return PowerFixture.first_room(_state, &"room_power_plant").id


func test_bank_entries_exist_with_files() -> void:
	for id: StringName in SoundBankBase.entries():
		var entry: SoundEntry = SoundBankBase.entries()[id]
		for path: String in entry.takes:
			assert_bool(ResourceLoader.exists(path)).is_true()
	assert_bool(SoundBankBase.entries()[&"build_loop"].stops_on_pause).is_true()


func test_loading_logs_only_the_loops() -> void:
	assert_array(_audio.debug_log).contains_exactly([&"power_plant_hum"])
	assert_bool(_audio.is_loop_running(BaseAudioDriver.HUM_KEY)).is_true()
	assert_bool(_audio.is_loop_running(BaseAudioDriver.BUILD_KEY)).is_false()


func test_last_plant_off_is_a_blackout_and_stops_the_hum() -> void:
	_audio.debug_log.clear()
	_switch(_plant(), false)
	assert_array(_audio.debug_log).contains_exactly([&"power_blackout"])
	_audio.advance(2.0)
	assert_bool(_audio.is_loop_running(BaseAudioDriver.HUM_KEY)).is_false()
	_audio.debug_log.clear()
	_switch(_plant(), true)
	assert_array(_audio.debug_log).contains_exactly([&"power_plant_start", &"power_plant_hum"])


func test_second_plant_start_stop_and_hum_volume() -> void:
	var second: RoomState = _state.base.add_room(&"room_power_plant", 1, Vector2i(24, 2))
	_driver._process(0.016)
	_audio.debug_log.clear()
	_switch(second.id, false)
	assert_array(_audio.debug_log).contains_exactly([&"power_plant_stop"])
	_switch(second.id, true)
	assert_array(_audio.debug_log).contains([&"power_plant_start"])
	assert_float(BaseSoundSnapshot.hum_volume(2)).is_greater(BaseSoundSnapshot.hum_volume(1))


func test_room_on_off_is_one_sound() -> void:
	var lab: StringName = PowerFixture.lab(_state).id
	_driver._process(0.016)
	_audio.debug_log.clear()
	_switch(lab, false)
	assert_array(_audio.debug_log).contains_exactly([&"power_room_off"])
	_switch(lab, true)
	assert_array(_audio.debug_log).contains_exactly([&"power_room_off", &"power_room_on"])


func test_build_loop_follows_the_work() -> void:
	var lab: RoomState = _state.base.add_room(&"room_research_lab", 2, Vector2i(20, 2))
	lab.build_ticks_left = 5
	_audio.debug_log.clear()
	EventBus.room_build_started.emit(lab.site_key())
	assert_array(_audio.debug_log).contains_exactly([&"build_loop", &"build_start"])
	lab.build_ticks_left = 0
	_audio.debug_log.clear()
	EventBus.room_built.emit(lab.site_key())
	assert_array(_audio.debug_log).contains_exactly([&"build_done"])
	_audio.advance(2.0)
	assert_bool(_audio.is_loop_running(BaseAudioDriver.BUILD_KEY)).is_false()


func test_snapshot_ignores_new_rooms_and_counts_dig() -> void:
	var before: BaseSoundSnapshot = BaseSoundSnapshot.take(_state)
	var lab: RoomState = _state.base.add_room(&"room_research_lab", 2, Vector2i(20, 2))
	var after: BaseSoundSnapshot = BaseSoundSnapshot.take(_state)
	assert_array(BaseSoundSnapshot.changes(before, after)).is_empty()
	lab.build_ticks_left = 3
	_state.base.start_dig(4)
	assert_int(BaseSoundSnapshot.take(_state).work).is_equal(2)


func test_brownout_and_event_one_shots() -> void:
	_audio.debug_log.clear()
	EventBus.supply_dropped.emit(&"room_1", 0, 1)
	EventBus.capacitors_installed.emit(10.0)
	EventBus.level_dug.emit(2)
	EventBus.room_demolished.emit(&"room_9")
	EventBus.room_damaged.emit(&"room_1")
	EventBus.room_repaired.emit(&"room_1")
	EventBus.door_changed.emit(1, Vector2i.ZERO)
	assert_array(_audio.debug_log).contains_exactly(
		[
			&"power_brownout",
			&"power_capacitors",
			&"build_dig_done",
			&"build_demolish",
			&"base_damage",
			&"base_repair",
			&"build_door"
		]
	)
