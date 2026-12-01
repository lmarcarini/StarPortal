## Tests for the kit projects (M13-01): each stays hidden until a world record shows its
## condition (the fact known, at least Estimated, at the kit's band or worse up to Extreme); a
## tier-3 kit also needs its tier-1/2 kit's project; finishing a project develops the kit once.
## Bible: docs/content/act1-locations.md section 3 (kits)
extends GdUnitTestSuite

const DialFixture := preload("res://tests/gate/dial_fixture.gd")
const WORLD: StringName = DialFixture.OPEN_ID
const KIT_PROJECTS: Array[StringName] = [
	&"develop_cold_weather_gear",
	&"develop_desert_gear",
	&"develop_rebreathers",
	&"develop_dosimetry",
	&"develop_climbing_rig",
	&"develop_cooled_suits",
	&"develop_arctic_habitat",
	&"develop_radiation_suits",
	&"develop_sealed_suits",
]

var _state: GameState
var _facts: WorldFacts


func before_test() -> void:
	TranslationServer.set_locale("en")
	_state = ResearchFixture.state()
	ResearchFixture.workshop(_state)
	_state.galaxy = DialFixture.galaxy()
	_facts = WorldFacts.new()
	_facts.world_id = WORLD
	_facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	_facts.temperature_coldest_c = 0
	_facts.temperature_hottest_c = 20
	_state.galaxy.get_world(WORLD).authored_facts = _facts


func _shown() -> Array[StringName]:
	var found: Array[StringName] = []
	for def: ResearchDef in ResearchRules.visible_projects(_state, &"engineering"):
		found.append(def.id)
	return found


func _know(fact: WorldReport.Fact, confidence: WorldReport.Confidence) -> void:
	WorldProgress.raise_fact(
		_state, WorldProgress.FactChange.create(WORLD, fact, confidence, &"test")
	)


func _finish(project: StringName) -> void:
	_state.research.revealed.append(project)
	ResearchSystem.finish(_state, _state.research_defs[project], &"")


func test_no_kit_project_shows_at_the_start() -> void:
	for project: StringName in KIT_PROJECTS:
		assert_bool(_state.research_defs.has(project)).is_true()
		assert_array(_shown()).not_contains([project])


## Harsh cold shows only once the extremes are known; an unknown fact shows nothing.
func test_harsh_cold_shows_cold_weather_gear_once_known() -> void:
	_facts.temperature_coldest_c = -30
	assert_array(_shown()).not_contains([&"develop_cold_weather_gear"])
	_know(WorldReport.Fact.TEMPERATURE, WorldReport.Confidence.GOOD)
	assert_array(_shown()).not_contains([&"develop_cold_weather_gear"])
	_know(WorldReport.Fact.TEMPERATURE_EXTREMES, WorldReport.Confidence.POOR)
	assert_array(_shown()).contains([&"develop_cold_weather_gear"])
	assert_array(_shown()).not_contains([&"develop_arctic_habitat", &"develop_desert_gear"])
	ResearchSystem.reveal_new(_state)
	assert_array(_state.research.revealed).contains([&"develop_cold_weather_gear"])


## Extreme cold shows the gear too; Arctic habitat waits for the gear to be developed.
func test_extreme_cold_needs_the_gear_first() -> void:
	_facts.temperature_coldest_c = -80
	_know(WorldReport.Fact.TEMPERATURE_EXTREMES, WorldReport.Confidence.FAIR)
	assert_array(_shown()).contains([&"develop_cold_weather_gear"])
	assert_array(_shown()).not_contains([&"develop_arctic_habitat"])
	_finish(&"develop_cold_weather_gear")
	assert_array(_shown()).contains([&"develop_arctic_habitat"])


## Thin air shows Rebreathers; a canopy site shows the Climbing rig; a seabed (Beyond) shows no
## kit; a severe biohazard shows Sealed suits once Rebreathers are developed.
func test_other_conditions() -> void:
	_facts.atmosphere = WorldDef.Atmosphere.THIN
	_facts.ring_site = WorldDef.RingSite.SEABED
	_facts.biohazard = WorldDef.Biohazard.HIGH
	for fact: WorldReport.Fact in [
		WorldReport.Fact.ATMOSPHERE, WorldReport.Fact.RING_SITE, WorldReport.Fact.BIOHAZARD
	]:
		_know(fact, WorldReport.Confidence.POOR)
	assert_array(_shown()).contains([&"develop_rebreathers"])
	assert_array(_shown()).not_contains([&"develop_climbing_rig", &"develop_sealed_suits"])
	_facts.ring_site = WorldDef.RingSite.CANOPY
	assert_array(_shown()).contains([&"develop_climbing_rig"])
	_finish(&"develop_rebreathers")
	assert_array(_shown()).contains([&"develop_sealed_suits"])


## Finishing a kit project develops the kit once; a second time changes nothing.
func test_finishing_develops_the_kit_once() -> void:
	_finish(&"develop_desert_gear")
	assert_array(_state.research.kits).is_equal([ConditionRules.DESERT_GEAR])
	var effect := DevelopKitEffect.new()
	effect.kit = ConditionRules.DESERT_GEAR
	assert_bool(StoryRules.apply(_state, effect, &"test")).is_false()
	assert_array(_state.research.kits).is_equal([ConditionRules.DESERT_GEAR])
	effect.kit = &""
	assert_bool(StoryRules.apply(_state, effect, &"test")).is_false()


## The kit strings exist in both locales.
func test_kit_strings_translate() -> void:
	var keys: Array[StringName] = [&"STORY_FX_DEVELOP_KIT", &"COND_RECORD_SHOWS"]
	for project: StringName in KIT_PROJECTS:
		var def: ResearchDef = _state.research_defs[project]
		keys.append_array([def.name_key, def.line_key])
		keys.append(
			StringName("KIT_" + String(project).trim_prefix("develop_").to_upper() + "_NAME")
		)
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for key: StringName in keys:
			assert_str(String(TranslationServer.translate(key))).is_not_equal(String(key))
	TranslationServer.set_locale("en")
