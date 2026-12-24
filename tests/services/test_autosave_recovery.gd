## Tests for an autosave cut short by a crash: a complete one is put in place, a partial one is
## left alone.
## Bible: technical-architecture.md#save-system
extends GdUnitTestSuite

const SaveServiceScript := preload("res://src/services/save_service.gd")

var _service: SaveServiceScript


func before_test() -> void:
	_service = SaveServiceScript.new()
	_service.saves_dir = "user://test_saves_%d_%d" % [Time.get_ticks_usec(), get_instance_id()]


func after_test() -> void:
	_remove_dir(_service.saves_dir)
	_service.free()


func _remove_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for file_name: String in dir.get_files():
		DirAccess.remove_absolute(path.path_join(file_name))
	DirAccess.remove_absolute(path)


func _state_at_tick(tick: int) -> GameState:
	var state := ClassicStart.new_game(12345)
	state.clock.tick = tick
	return state


func _write_text(slot: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(_service.saves_dir)
	var file := FileAccess.open(_service.saves_dir.path_join(slot), FileAccess.WRITE)
	file.store_string(text)
	file.close()


## A crash between the rotation steps of an autosave: wherever it stopped, listing the slots puts
## the newest save first and loses no other.
func test_autosave_cut_short_is_recovered() -> void:
	for moves: int in 3:
		for tick: int in [100, 200, 300]:
			assert_bool(_service.autosave(_state_at_tick(tick)).is_ok).is_true()
		_service.save_game(_state_at_tick(400), &"newest")
		DirAccess.rename_absolute(
			_service.slot_path(&"newest"), _service.slot_path(&"autosave_1") + ".tmp"
		)
		if moves >= 1:
			DirAccess.rename_absolute(
				_service.slot_path(&"autosave_2"), _service.slot_path(&"autosave_3")
			)
		if moves >= 2:
			DirAccess.rename_absolute(
				_service.slot_path(&"autosave_1"), _service.slot_path(&"autosave_2")
			)
		_service.list_slots()
		var ticks: Array[int] = []
		for index: int in range(1, 4):
			var loaded: GameState = _service.load_game(StringName("autosave_%d" % index)).value
			ticks.append(loaded.clock.tick)
		assert_array(ticks).is_equal([400, 300, 200])
		assert_bool(FileAccess.file_exists(_service.slot_path(&"autosave_1") + ".tmp")).is_false()


## A half-written autosave is never put in place of a good one.
func test_partial_autosave_is_not_recovered() -> void:
	_service.autosave(_state_at_tick(100))
	_write_text("autosave_1.json.tmp", '{"format_version": 1, "tick": 9, "sta')
	assert_bool(_service.recover_autosave()).is_false()
	var loaded: GameState = _service.load_game(&"autosave_1").value
	assert_int(loaded.clock.tick).is_equal(100)
