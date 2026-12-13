## Tests for the mission sheet's Brings back line (M12-03): the record sections the team's
## professions fill, in record order; a hover line per profession naming its fields; and what the
## base knows of a threat category (KnownThreats) for the stars.
## Bible: docs/content/location-record.md sections 3 and 4 (Step 4)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")

var _locale: String = ""


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func test_sections_in_record_order() -> void:
	var analyst: Array[StringName] = [StartingStaff.ANALYST]
	assert_array(BringsBackText.sections(analyst)).is_equal([&"TEAM_BRINGS_DISCOVERIES"])
	var soldier_engineer: Array[StringName] = [StartingStaff.SOLDIER, StartingStaff.ENGINEER]
	(
		assert_array(BringsBackText.sections(soldier_engineer))
		. is_equal(
			[
				&"TEAM_BRINGS_OVERVIEW",
				&"TEAM_BRINGS_ENVIRONMENT",
				&"TEAM_BRINGS_THREATS",
				&"TEAM_BRINGS_DISCOVERIES",
				&"TEAM_BRINGS_RESOURCES",
			]
		)
	)
	assert_str(BringsBackText.line([])).is_equal("Brings back: —")
	assert_str(BringsBackText.line(analyst)).is_equal("Brings back: Discoveries")


func test_help_gives_each_profession_one_summary_line() -> void:
	var roles: Array[StringName] = [StartingStaff.MEDIC, StartingStaff.MEDIC]
	var help: String = BringsBackText.help(roles)
	assert_int(help.split("\n").size()).is_equal(1)
	assert_str(help).is_equal("Medic: Water, biohazards and medicines")
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for role: StringName in ProfessionReturns.FIELDS:
			assert_str(BringsBackText.summary(role)).not_contains("TEAM_BRINGS")
			for fact: WorldReport.Fact in ProfessionReturns.FIELDS[role]:
				var name: String = BringsBackText.field_name(fact)
				assert_bool(name.is_empty() or name.begins_with("RECORD_")).is_false()


func test_known_threats_by_state() -> void:
	var game: GameState = Fixture.state()
	var world: StringName = Fixture.WORLD_ID
	var hostile: ThreatRules.Category = ThreatRules.Category.HOSTILE
	game.worlds.reports.erase(world)
	assert_bool(KnownThreats.of(game, world, hostile).is_known()).is_false()
	var fact: WorldReport.Fact = WorldProgress.category_fact(hostile)
	WorldProgress.raise_fact(
		game, WorldProgress.FactChange.create(world, fact, WorldReport.Confidence.FAIR, &"t")
	)
	var known: KnownThreats.Known = KnownThreats.of(game, world, hostile)
	var facts: WorldFacts = WorldFactRules.facts_for_id(game.galaxy, world)
	assert_int(known.low).is_equal(ThreatRules.level_of(facts, hostile))
	assert_int(known.high).is_equal(known.low)
