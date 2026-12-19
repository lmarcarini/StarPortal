## Tests for DroneRules (M11-04; a scout since 2026-12-13): the loss table (None and Low safe;
## Moderate 3%; High 12%), the outcome of a roll, the categories a flight rolls against and the
## one a loss points at, the bay, the thermal camera, and a loss raising an estimate.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)
extends GdUnitTestSuite

const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")

const _L := ThreatRules.Level
const _C := ThreatRules.Category


## The default table matches the doc's starting values, with or without a balance.
func test_loss_table() -> void:
	var balance := BalanceConfig.new()
	for config: BalanceConfig in [balance, null]:
		assert_int(DroneRules.loss_percent(config, _L.NONE)).is_equal(0)
		assert_int(DroneRules.loss_percent(config, _L.LOW)).is_equal(0)
		assert_int(DroneRules.loss_percent(config, _L.MODERATE)).is_equal(3)
		assert_int(DroneRules.loss_percent(config, _L.HIGH)).is_equal(12)


## A roll below the loss chance loses the Drone; anything else brings it back.
func test_outcome_of_a_roll() -> void:
	assert_int(DroneRules.outcome(0, 12)).is_equal(DroneRules.Outcome.LOST)
	assert_int(DroneRules.outcome(11, 12)).is_equal(DroneRules.Outcome.LOST)
	assert_int(DroneRules.outcome(12, 12)).is_equal(DroneRules.Outcome.OK)
	assert_int(DroneRules.outcome(0, 0)).is_equal(DroneRules.Outcome.OK)


## A flight rolls against the location's one threat level (M18), and a loss points at the first
## of Environmental and Hostile at the higher level of the two.
func test_risk_level_and_likeliest_category() -> void:
	assert_array(DroneRules.RISK_CATEGORIES).is_equal([_C.ENVIRONMENTAL, _C.HOSTILE])
	var facts: WorldFacts = ProbeFixture.facts()
	facts.animals = WorldDef.Animals.LARGE
	facts.location_type = WorldDef.LocationType.RUINS
	facts.energy_potential = WorldDef.Amount.HIGH
	var hostile: int = ThreatRules.level_of(facts, _C.HOSTILE)
	var environmental: int = ThreatRules.level_of(facts, _C.ENVIRONMENTAL)
	assert_int(hostile).is_equal(_L.MODERATE)
	assert_int(ThreatRules.level_of(facts, _C.TECHNOLOGICAL)).is_equal(_L.HIGH)
	assert_int(DroneRules.risk_level(facts)).is_equal(ThreatRules.highest_level(facts))
	assert_int(DroneRules.risk_level(facts)).is_equal(_L.HIGH)
	var expected: ThreatRules.Category = _C.HOSTILE if hostile > environmental else _C.ENVIRONMENTAL
	assert_int(DroneRules.likeliest_category(facts)).is_equal(expected)


## A new game has the bay and its Drone, without the thermal camera until E16 is done.
func test_bay_and_thermal() -> void:
	var state: GameState = ProbeFixture.state()
	assert_bool(DroneRules.has_bay(state)).is_true()
	assert_int(state.probes.rack).is_equal(DroneRules.BAY_SIZE)
	assert_int(DroneRules.owned(state)).is_equal(1)
	assert_bool(DroneRules.has_thermal(state)).is_false()
	state.research.done.append(DroneRules.THERMAL_RESEARCH)
	assert_bool(DroneRules.has_thermal(state)).is_true()


## The measuring modules are gone: no installation is left for them, and E16 is the thermal
## camera.
func test_modules_dropped() -> void:
	for id: StringName in [
		&"installation_drone_sensor",
		&"installation_drone_sampler",
		&"installation_drone_long_range",
		&"installation_drone_spectrometer",
	]:
		assert_object(Registry.get_def(id)).is_null()
	var thermal := Registry.get_def(DroneRules.THERMAL_RESEARCH) as ResearchDef
	assert_object(thermal).is_not_null()
	assert_str(String(thermal.name_key)).is_equal("RESEARCH_MOTH_MK2_NAME")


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
