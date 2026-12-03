## Tests for DroneRules (M11-04): the risk table (None and Low safe; Moderate 10% / 3%; High
## 25% / 12%), the outcome of a roll, the categories a flight rolls against and the one a loss
## points at, the flight's length, the bay and the modules, and a loss raising an estimate.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)
extends GdUnitTestSuite

const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")

const _L := ThreatRules.Level
const _C := ThreatRules.Category


## The default table matches the doc's starting values, with or without a balance.
func test_risk_table() -> void:
	var balance := BalanceConfig.new()
	for config: BalanceConfig in [balance, null]:
		assert_int(DroneRules.failure_percent(config, _L.NONE)).is_equal(0)
		assert_int(DroneRules.failure_percent(config, _L.LOW)).is_equal(0)
		assert_int(DroneRules.failure_percent(config, _L.MODERATE)).is_equal(10)
		assert_int(DroneRules.failure_percent(config, _L.HIGH)).is_equal(25)
		assert_int(DroneRules.loss_percent(config, _L.LOW)).is_equal(0)
		assert_int(DroneRules.loss_percent(config, _L.MODERATE)).is_equal(3)
		assert_int(DroneRules.loss_percent(config, _L.HIGH)).is_equal(12)


## A roll below the loss chance loses the Drone; below loss and failure together, fails.
func test_outcome_of_a_roll() -> void:
	assert_int(DroneRules.outcome(0, 25, 12)).is_equal(DroneRules.Outcome.LOST)
	assert_int(DroneRules.outcome(11, 25, 12)).is_equal(DroneRules.Outcome.LOST)
	assert_int(DroneRules.outcome(12, 25, 12)).is_equal(DroneRules.Outcome.FAILED)
	assert_int(DroneRules.outcome(36, 25, 12)).is_equal(DroneRules.Outcome.FAILED)
	assert_int(DroneRules.outcome(37, 25, 12)).is_equal(DroneRules.Outcome.OK)
	assert_int(DroneRules.outcome(0, 0, 0)).is_equal(DroneRules.Outcome.OK)


## Environmental and Hostile always; Technological with the Long-range flight, which also
## makes the flight longer.
func test_risk_categories_and_length() -> void:
	var none: Array[DroneRules.Module] = []
	var long_range: Array[DroneRules.Module] = [DroneRules.Module.LONG_RANGE]
	assert_array(DroneRules.risk_categories(none)).is_equal([_C.ENVIRONMENTAL, _C.HOSTILE])
	assert_array(DroneRules.risk_categories(long_range)).is_equal(
		[_C.ENVIRONMENTAL, _C.HOSTILE, _C.TECHNOLOGICAL]
	)
	assert_int(DroneRules.flight_ticks(none)).is_equal(DroneRules.FLIGHT_TICKS)
	assert_int(DroneRules.flight_ticks(long_range)).is_equal(
		DroneRules.FLIGHT_TICKS + DroneRules.LONG_RANGE_TICKS
	)


## The risk level is the highest real level rolled against, and a loss points at the first
## category at that level; Technological counts only with the Long-range flight.
func test_risk_level_and_likeliest_category() -> void:
	var facts: WorldFacts = ProbeFixture.facts()
	facts.animals = WorldDef.Animals.LARGE
	facts.location_type = WorldDef.LocationType.RUINS
	facts.energy_potential = WorldDef.Amount.HIGH
	var none: Array[DroneRules.Module] = []
	var long_range: Array[DroneRules.Module] = [DroneRules.Module.LONG_RANGE]
	var hostile: int = ThreatRules.level_of(facts, _C.HOSTILE)
	assert_int(hostile).is_equal(_L.MODERATE)
	assert_int(ThreatRules.level_of(facts, _C.TECHNOLOGICAL)).is_equal(_L.HIGH)
	assert_int(DroneRules.risk_level(facts, none)).is_equal(
		maxi(hostile, ThreatRules.level_of(facts, _C.ENVIRONMENTAL))
	)
	assert_int(DroneRules.risk_level(facts, long_range)).is_equal(_L.HIGH)
	assert_int(DroneRules.likeliest_category(facts, long_range)).is_equal(_C.TECHNOLOGICAL)


## A new game has the bay and its Drone; modules show once built.
func test_bay_and_modules() -> void:
	var state: GameState = ProbeFixture.state()
	assert_bool(DroneRules.has_bay(state)).is_true()
	assert_int(state.probes.rack).is_equal(DroneRules.BAY_SIZE)
	assert_int(DroneRules.owned(state)).is_equal(1)
	assert_array(DroneRules.fitted(state)).is_empty()
	ProbeFixture.fit(state, DroneRules.Module.SPECTROMETER)
	ProbeFixture.fit(state, DroneRules.Module.SENSOR)
	assert_array(DroneRules.fitted(state)).is_equal(
		[DroneRules.Module.SENSOR, DroneRules.Module.SPECTROMETER]
	)


## Every module's installation exists, in the Gate Room, behind its research.
func test_module_installations() -> void:
	var research: Array[StringName] = [
		&"atmospheric_sampling", &"sample_canister", &"moth_mk2", &"field_spectrometer"
	]
	for module: int in DroneRules.MODULE_DEFS.size():
		var def := Registry.get_def(DroneRules.MODULE_DEFS[module]) as InstallationDef
		assert_object(def).is_not_null()
		assert_array(def.hosts).is_equal([StartingBase.GATE_ROOM_DEF])
		assert_str(String(def.requires_research)).is_equal(String(research[module]))
		assert_object(Registry.get_def(def.requires_research)).is_not_null()


## Losses raise an estimate's top a step each, never past High; an Unknown category becomes
## Low; a certain one does not move.
func test_estimate_after_losses() -> void:
	var estimate := PhotoCues.Estimate.new()
	estimate.is_known = true
	estimate.low = _L.LOW
	estimate.high = _L.MODERATE
	var once: PhotoCues.Estimate = DroneRules.estimate_after_losses(estimate, 1)
	assert_int(once.low).is_equal(_L.LOW)
	assert_int(once.high).is_equal(_L.HIGH)
	assert_int(DroneRules.estimate_after_losses(estimate, 5).high).is_equal(_L.HIGH)
	assert_int(estimate.high).is_equal(_L.MODERATE)
	var unknown := PhotoCues.Estimate.new()
	var raised: PhotoCues.Estimate = DroneRules.estimate_after_losses(unknown, 1)
	assert_bool(raised.is_known).is_true()
	assert_int(raised.low).is_equal(_L.LOW)
	assert_int(raised.high).is_equal(_L.LOW)
	assert_int(DroneRules.estimate_after_losses(unknown, 2).high).is_equal(_L.MODERATE)
	var certain := PhotoCues.Estimate.new()
	certain.is_known = true
	certain.is_certain = true
	certain.low = _L.HIGH
	certain.high = _L.HIGH
	assert_int(DroneRules.estimate_after_losses(certain, 3).high).is_equal(_L.HIGH)
