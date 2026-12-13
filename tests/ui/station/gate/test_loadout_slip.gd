## Tests for the loadout slip packing the team's kits (noise audit, 2026-12-12): the team takes
## the kit a known condition needs and shows no keys while the kits fit; keys offer the needed
## kits only when they outnumber the slots, and the player's pick stays.
## Bible: docs/content/act1-locations.md section 3 (the loadout)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null


func before_test() -> void:
	_simulation = Fixture.simulation(Fixture.state())
	SimClock.start(_simulation)
	_holder = Control.new()
	_holder.size = Vector2(1920, 1080)
	_holder.theme = UiThemeBuilder.build(1.0)
	add_child(_holder)
	_view = VIEW.instantiate() as GateStationView
	_holder.add_child(_view)
	_view.setup(_simulation)
	ProbeFixture.open(_simulation)
	_view.get_rail().refresh()


func after_test() -> void:
	SimClock.stop()
	_holder.free()


## The team packs the kit a known condition needs; no keys while it fits (noise audit).
func test_the_team_packs_the_needed_kit() -> void:
	_cold_world()
	_know_cold()
	var state: GameState = _simulation.state
	state.research.kits.append_array([ConditionRules.ARCTIC_HABITAT, ConditionRules.DESERT_GEAR])
	_view.get_rail().press(&"team")
	var sheet: MissionSheet = _view.get_mission_sheet()
	var slip: LoadoutPanel = sheet.get_loadout()
	assert_array(sheet.get_draft().loadout).is_equal([ConditionRules.ARCTIC_HABITAT])
	assert_int(slip.get_kit_keys().size()).is_equal(0)
	assert_str(slip.needs_text(slip.get_lines()[0])).is_empty()
	assert_str(slip.packed_text(slip.get_lines()[0])).is_equal("Packed: Arctic habitat")


## With more needed kits than slots, keys offer the needed kits and the player's pick stays.
func test_keys_show_when_the_needed_kits_outnumber_the_slots() -> void:
	var facts: WorldFacts = _cold_world()
	facts.atmosphere = WorldDef.Atmosphere.TOXIC
	facts.radiation = WorldDef.Radiation.HIGH
	_know_cold()
	for fact: WorldReport.Fact in [WorldReport.Fact.ATMOSPHERE, WorldReport.Fact.RADIATION]:
		WorldProgress.raise_fact(
			_simulation.state,
			WorldProgress.FactChange.create(
				Fixture.WORLD_ID, fact, WorldReport.Confidence.GOOD, &"test"
			)
		)
	_simulation.state.research.kits.append_array(
		[ConditionRules.ARCTIC_HABITAT, ConditionRules.SEALED_SUITS, ConditionRules.RADIATION_SUITS]
	)
	_view.get_rail().press(&"team")
	var sheet: MissionSheet = _view.get_mission_sheet()
	assert_int(sheet.get_loadout().get_kit_keys().size()).is_equal(3)
	assert_int(sheet.get_draft().loadout.size()).is_equal(2)
	var first: StringName = sheet.get_draft().loadout[0]
	sheet.toggle_kit(first)
	sheet.toggle_kit(ConditionRules.RADIATION_SUITS)
	assert_bool(first in sheet.get_draft().loadout).is_false()
	assert_bool(ConditionRules.RADIATION_SUITS in sheet.get_draft().loadout).is_true()


func _cold_world() -> WorldFacts:
	var facts: WorldFacts = _simulation.state.galaxy.get_world(Fixture.WORLD_ID).authored_facts
	facts.temperature_coldest_c = -80
	return facts


func _know_cold() -> void:
	var change := WorldProgress.FactChange.create(
		Fixture.WORLD_ID,
		WorldReport.Fact.TEMPERATURE_EXTREMES,
		WorldReport.Confidence.GOOD,
		&"test"
	)
	WorldProgress.raise_fact(_simulation.state, change)
