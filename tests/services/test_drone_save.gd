## Tests for M11-04's save v37 (SaveStepV37): a v36 save's pole camera, canister, MOTH run and
## Ring scans go; a MOTH in the rack or out becomes the Drone in the bay, else the earliest
## replacement on order stays; photos are kept; the Drone flights counter starts at the MOTH runs
## and canisters sent; the result validates and loads.
## Bible: technical-architecture.md#save-system; docs/content/location-record.md section 4
extends GdUnitTestSuite


func _json(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data))


## A v36 save's state from a new game, with [param probes] as its old probes data.
func _v36_state(probes: Dictionary) -> Dictionary:
	var state: Dictionary = _json(ClassicStart.new_game(5, BalanceConfig.new()).to_dict())
	state["probes"] = probes
	var worlds: Dictionary = state["worlds"]
	worlds["pole_camera_world_id"] = "world_a"
	worlds["pole_camera_ticks_left"] = 3
	var flags: Dictionary = state["flags"]
	flags["count_moth_runs"] = 4
	flags["count_canisters_sent"] = 2
	return state


func _old_probes(rack: int, moth_out: bool, reorders: Array) -> Dictionary:
	var moth: Variant = null
	if moth_out:
		moth = {
			"world_id": "world_a",
			"battery_left": 9,
			"scan": "",
			"target_id": "",
			"scan_ticks_left": 0,
			"done": [],
		}
	return {
		"canister_world_id": "world_a",
		"canister_ticks_left": 4,
		"moth": moth,
		"rack": rack,
		"reorders": reorders,
		"photos": [{"world_id": "world_a", "kind": "sky", "target_id": "", "tick": 7}],
		"ring_scanned": {"world_a": true},
	}


func _migrate(state: Dictionary) -> Dictionary:
	var result: Result = SaveMigrator.migrate({"format_version": 36, "tick": 0, "state": state})
	assert_bool(result.is_ok).is_true()
	var migrated: Dictionary = result.value
	assert_int(SaveFields.read_int(migrated["format_version"])).is_equal(
		SaveMigrator.TARGET_VERSION
	)
	var migrated_state: Dictionary = migrated["state"]
	assert_array(GameState.validate_dict(migrated_state)).is_empty()
	return migrated_state


## A rack of two with a MOTH out becomes one Drone in the bay; the old fields go, photos stay.
func test_moths_become_the_drone() -> void:
	var state: Dictionary = _v36_state(_old_probes(1, true, []))
	var migrated: Dictionary = _migrate(state)
	var probes: Dictionary = migrated["probes"]
	assert_dict(probes).contains_keys(["flight", "rack", "reorders", "photos", "losses"])
	assert_dict(probes).not_contains_keys(["canister_world_id", "moth", "ring_scanned"])
	var loaded: GameState = GameState.from_dict(migrated)
	assert_int(loaded.probes.rack).is_equal(1)
	assert_bool(loaded.probes.is_flight_out()).is_false()
	assert_array(loaded.probes.reorders).is_empty()
	assert_bool(loaded.probes.has_photo(&"world_a", "sky")).is_true()
	var worlds: Dictionary = migrated["worlds"]
	assert_dict(worlds).not_contains_keys(["pole_camera_world_id", "pole_camera_ticks_left"])
	assert_int(ProgressCounters.value(loaded, &"count_drone_flights")).is_equal(6)
	var input_probes: Dictionary = state["probes"]
	assert_bool(input_probes.has("moth")).is_true()


## With no MOTH in the rack or out, the earliest replacement on order stays; with none, the
## bay stays empty.
func test_reorders() -> void:
	var waiting: Dictionary = _v36_state(_old_probes(0, false, [90, 50]))
	var loaded: GameState = GameState.from_dict(_migrate(waiting))
	assert_int(loaded.probes.rack).is_equal(0)
	assert_array(loaded.probes.reorders).is_equal([90])
	var empty: GameState = GameState.from_dict(_migrate(_v36_state(_old_probes(0, false, []))))
	assert_int(empty.probes.rack).is_equal(0)
	assert_array(empty.probes.reorders).is_empty()


## A save with no state passes through.
func test_without_state() -> void:
	var data := {"format_version": 36}
	assert_dict(SaveStepV37.migrate(data)).is_equal(data)
