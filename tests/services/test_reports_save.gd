## Tests for M11-07's save v38 (SaveStepV38, ReportedFindings): what a world's reports were paid
## for saves and loads with WorldsState; bad entries are reported; a v37 save gains an empty
## "reported" and loads; the step leaves a v38 save alone.
## Bible: technical-architecture.md#save-system, docs/content/location-record.md section 6
extends GdUnitTestSuite


func _paid(kind: String, percent: int, rate: int) -> ReportedFindings.Paid:
	var paid := ReportedFindings.Paid.new()
	paid.kind = kind
	paid.percent = percent
	paid.rate = rate
	return paid


## Paid findings round-trip through WorldsState and validate.
func test_round_trip() -> void:
	var worlds := WorldsState.new()
	worlds.reported.record(&"world_a", "climate", _paid("climate:frozen", 50, 200))
	worlds.reported.record(&"world_a", "address", _paid("address", 100, 80))
	var data: Dictionary = JSON.parse_string(JSON.stringify(worlds.to_dict()))
	assert_array(WorldsState.validate_dict(data)).is_empty()
	var loaded := WorldsState.from_dict(data)
	var climate: ReportedFindings.Paid = loaded.reported.paid_of(&"world_a", "climate")
	assert_str(climate.kind).is_equal("climate:frozen")
	assert_int(climate.percent).is_equal(50)
	assert_int(climate.rate).is_equal(200)
	assert_int(loaded.reported.worlds_with_kind("address", &"world_b")).is_equal(1)
	assert_int(loaded.reported.worlds_with_kind("address", &"world_a")).is_equal(0)


## Bad entries are named: not objects, empty ids or kinds, percent or rate out of range.
func test_bad_entries_are_reported() -> void:
	assert_array(ReportedFindings.validate_dict([])).is_not_empty()
	assert_array(ReportedFindings.validate_dict({"": {}})).is_not_empty()
	var bad: Dictionary = {
		"world_a":
		{
			"climate": {"kind": "", "percent": 0, "rate": 5000},
			"x": "nope",
		}
	}
	assert_int(ReportedFindings.validate_dict(bad).size()).is_equal(4)
	var good: Dictionary = {"world_a": {"climate": {"kind": "climate", "percent": 10, "rate": 40}}}
	assert_array(ReportedFindings.validate_dict(good)).is_empty()


## A v37 save gains an empty "reported"; a v38 one is left alone; the target is v38.
func test_migration_from_v37() -> void:
	var data: Dictionary = {"format_version": 37, "state": {"worlds": {"statuses": {}}}}
	var migrated: Dictionary = SaveStepV38.migrate(data)
	var state: Dictionary = migrated["state"]
	var worlds: Dictionary = state["worlds"]
	assert_dict(worlds["reported"]).is_empty()
	var original_state: Dictionary = data["state"]
	var original_worlds: Dictionary = original_state["worlds"]
	assert_bool(original_worlds.has("reported")).is_false()
	worlds["reported"] = {"world_a": {}}
	assert_dict(SaveStepV38.migrate(migrated)).is_equal(migrated)
	assert_int(SaveMigrator.TARGET_VERSION).is_greater_equal(38)
