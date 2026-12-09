## Tests for the saved Drone state (M11-04), target states and the good threat's reasons: round
## trips through JSON, validation of bad data, and reasons stored only with a GOOD threat.
## Bible: docs/content/location-record.md section 4; m3-beyond-the-ring.md section 9 (saves)
extends GdUnitTestSuite


func _round_trip(data: Dictionary) -> Dictionary:
	var parsed: Variant = JSON.parse_string(JSON.stringify(data))
	return parsed


func _busy_probes() -> ProbesState:
	var probes := ProbesState.new()
	probes.flight = DroneFlight.create(&"world_a", 3)
	probes.rack = 0
	probes.add_photo(&"world_a", "wide", &"", 12)
	probes.add_photo(&"world_a", "close_look", &"iron_object", 12)
	probes.add_loss(&"world_b", ThreatRules.Category.HOSTILE)
	probes.add_loss(&"world_b", ThreatRules.Category.HOSTILE)
	probes.add_loss(&"world_b", ThreatRules.Category.TECHNOLOGICAL)
	return probes


## A busy Drone state survives a JSON round trip and validates; losses count by category.
func test_round_trip() -> void:
	var data: Dictionary = _round_trip(_busy_probes().to_dict())
	assert_array(ProbesState.validate_dict(data)).is_empty()
	var loaded: ProbesState = ProbesState.from_dict(data)
	assert_dict(loaded.to_dict()).is_equal(_busy_probes().to_dict())
	assert_int(loaded.losses_of(&"world_b", ThreatRules.Category.HOSTILE)).is_equal(2)
	assert_int(loaded.total_losses(&"world_b")).is_equal(3)
	assert_int(loaded.total_losses(&"world_a")).is_equal(0)
	assert_dict(loaded.to_dict()["losses"]).is_equal(
		{"world_b": {"hostile": 2, "technological": 1}}
	)
	assert_array(ProbesState.validate_dict(ProbesState.new().to_dict())).is_empty()


## Bad data is reported: a flight with no time left, too many Drones, an unknown photo kind or
## loss category.
func test_validation() -> void:
	var data: Dictionary = _busy_probes().to_dict()
	data["flight"]["ticks_left"] = 0
	assert_array(ProbesState.validate_dict(data)).is_not_empty()
	data = _busy_probes().to_dict()
	data["rack"] = 1
	assert_array(ProbesState.validate_dict(data)).is_not_empty()
	data["flight"] = null
	data["reorders"] = [5]
	assert_array(ProbesState.validate_dict(data)).is_not_empty()
	data = _busy_probes().to_dict()
	data["photos"] = [{"world_id": "a", "kind": "selfie", "target_id": "", "tick": 1}]
	assert_array(ProbesState.validate_dict(data)).is_not_empty()
	data = _busy_probes().to_dict()
	data["losses"] = {"world_b": {"weather": 1}}
	assert_array(ProbesState.validate_dict(data)).is_not_empty()


## Target states round-trip, only go up and validate their names.
func test_target_states() -> void:
	var states := TargetStates.new()
	assert_bool(states.raise(&"w", &"t", TargetStates.State.RECOVERED)).is_true()
	assert_bool(states.raise(&"w", &"t", TargetStates.State.RECOVERABLE)).is_false()
	var data: Dictionary = _round_trip(states.to_dict())
	assert_dict(data).is_equal({"w": {"t": "recovered"}})
	assert_int(TargetStates.from_dict(data).state_of(&"w", &"t")).is_equal(
		TargetStates.State.RECOVERED
	)
	assert_array(TargetStates.validate_dict({"w": {"t": "none"}})).is_not_empty()


## A team survey's GOOD threat stores its reasons in the world report, which survive saving;
## reasons on any other entry are refused by validation.
func test_good_threat_carries_reasons() -> void:
	var state := ClassicStart.new_game(1)
	var facts := WorldFacts.new()
	facts.threat = WorldDef.Threat.HIGH
	facts.is_guarded = true
	facts.life = WorldDef.Life.ANIMALS
	assert_bool(WorldProgress.raise_threat_good(state, &"w", &"team", facts)).is_true()
	var report: WorldReport = state.worlds.report_of(&"w")
	assert_array(report.threat_reasons()).contains_exactly(
		[&"THREAT_REASON_GUARDED", &"THREAT_REASON_ANIMALS"]
	)
	var data: Dictionary = _round_trip(report.to_dict())
	assert_array(WorldReport.validate_dict("w", data)).is_empty()
	assert_array(WorldReport.from_dict(data).threat_reasons()).is_equal(report.threat_reasons())
	data["threat"]["confidence"] = "fair"
	assert_array(WorldReport.validate_dict("w", data)).is_not_empty()
	assert_array(ThreatReasons.of(WorldFacts.new())).contains_exactly([&"THREAT_REASON_NONE"])
	var unguarded := WorldFacts.new()
	unguarded.threat = WorldDef.Threat.HIGH
	assert_array(ThreatReasons.of(unguarded)).not_contains([&"THREAT_REASON_GUARDED"])
