## Tests for the words at the top of the team report (DebriefOutcome) and on its day rows
## (DebriefDayText, DebriefDayRow), owner 2026-12-31: the headline always says how the job went and
## how the team is, a job not done says why, a team turned back says what to bring, the leader says
## what training was missing, and each check shows who rolled and the chance they had.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)
extends GdUnitTestSuite

const LANTERN: StringName = &"world_lantern"
const CHAMBER: Dictionary = {
	"event_id": "buried_chamber",
	"roller": "Nadia",
	"outcome": "serious",
	"untrained": true,
	"chance": 5,
}
const DUST: Dictionary = {"event_id": "dust_front", "roller": "Sara", "outcome": "wasted"}
const TURNED: Dictionary = {
	"event_id": "", "roller": "", "outcome": "turned_back", "conditions": [KitDef.Condition.TERRAIN]
}

var _locale: String = ""


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func _debrief(
	outcome: DebriefRules.Outcome, days: Array[Dictionary] = [], injuries: Dictionary = {}
) -> DebriefRules.Debrief:
	var debrief := DebriefRules.Debrief.new()
	debrief.outcome = outcome
	debrief.world_id = LANTERN
	debrief.leader = "Nadia"
	debrief.leader_id = &"p1"
	debrief.page = TripPage.new()
	debrief.page.days = days
	debrief.page.injuries = injuries
	return debrief


func test_the_headline_says_the_job_and_the_team() -> void:
	var well: DebriefRules.Debrief = _debrief(DebriefRules.Outcome.SUCCESS)
	assert_str(DebriefOutcome.headline(well)).is_equal("Job done, nobody hurt")
	assert_that(DebriefOutcome.colour(well)).is_equal(UiPalette.GOOD)
	var hurt: DebriefRules.Debrief = _debrief(
		DebriefRules.Outcome.SUCCESS, [CHAMBER], {"p1": "serious", "p2": "light"}
	)
	assert_str(DebriefOutcome.headline(hurt)).is_equal("Job done, 2 hurt")
	assert_that(DebriefOutcome.colour(hurt)).is_equal(UiPalette.WARN)
	var dead: DebriefRules.Debrief = _debrief(
		DebriefRules.Outcome.EARLY, [], {"p2": "deceased", "p3": "light"}
	)
	assert_str(DebriefOutcome.headline(dead)).is_equal("Came home early, 1 dead, 1 hurt")
	assert_that(DebriefOutcome.colour(dead)).is_equal(UiPalette.ALARM)
	assert_str(DebriefOutcome.headline(_debrief(DebriefRules.Outcome.LOST))).is_equal("Team lost")


func test_the_leader_looks_as_the_trip_went() -> void:
	var done: DebriefRules.Outcome = DebriefRules.Outcome.SUCCESS
	var cases: Array[Array] = [
		[_debrief(done), &"pleased"],
		[_debrief(done, [], {&"p1": "light"}), &"pained"],
		[_debrief(done, [], {&"p2": "light"}), &"worried"],
		[_debrief(done, [], {&"p1": "light", &"p2": "deceased"}), &"sad"],
		[_debrief(DebriefRules.Outcome.FAILED), &"worried"],
		[_debrief(DebriefRules.Outcome.EARLY), &"wary"],
		[_debrief(DebriefRules.Outcome.LOST), &"sad"],
	]
	for case: Array in cases:
		var debrief: DebriefRules.Debrief = case[0]
		assert_that(DebriefOutcome.mood(debrief)).is_equal(case[1])


func test_a_job_not_done_names_the_day_that_cost_it() -> void:
	var failed: DebriefRules.Debrief = _debrief(DebriefRules.Outcome.FAILED, [CHAMBER, DUST])
	assert_str(DebriefOutcome.headline(failed)).starts_with("Job not done")
	assert_str(DebriefOutcome.why(failed)).contains("Day 2").contains("Dust front")
	assert_str(DebriefOutcome.why(_debrief(DebriefRules.Outcome.SUCCESS, [CHAMBER]))).is_empty()


func test_a_trip_without_a_page_still_reads() -> void:
	var debrief: DebriefRules.Debrief = _debrief(DebriefRules.Outcome.FAILED)
	debrief.page = null
	assert_str(DebriefOutcome.headline(debrief)).is_equal("Job not done, nobody hurt")
	assert_str(DebriefOutcome.why(debrief)).is_not_empty()
	assert_str(DebriefOutcome.words(debrief)).is_not_empty()


func test_a_team_turned_back_says_why_and_what_to_bring() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var state: GameState = ClassicStart.new_game(11, defs.balance)
	assert_bool(GameSetup.build_new(state, defs).is_ok).is_true()
	var debrief: DebriefRules.Debrief = _debrief(DebriefRules.Outcome.EARLY, [TURNED])
	assert_str(DebriefOutcome.headline(debrief)).is_equal("Turned back, nobody hurt")
	assert_str(DebriefOutcome.why(debrief)).contains("too high")
	assert_str(DebriefOutcome.needs(debrief, state)).contains("develop first: Climbing rig")
	state.research.kits.append(ConditionRules.CLIMBING_RIG)
	assert_str(DebriefOutcome.needs(debrief, state)).contains("pack: Climbing rig")
	# A page saved before the conditions were kept still says it turned back.
	debrief.page.days = [{"event_id": "", "roller": "", "outcome": "turned_back"}]
	assert_str(DebriefOutcome.why(debrief)).is_not_empty()
	assert_str(DebriefOutcome.needs(debrief, state)).is_empty()


func test_the_leader_says_what_training_was_missing() -> void:
	var words: String = DebriefOutcome.words(
		_debrief(DebriefRules.Outcome.SUCCESS, [CHAMBER, DUST])
	)
	assert_str(words).contains("Engineer")
	assert_str(DebriefOutcome.words(_debrief(DebriefRules.Outcome.SUCCESS, [DUST]))).not_contains(
		":"
	)
	assert_str(DebriefOutcome.words(_debrief(DebriefRules.Outcome.LOST))).is_empty()
	(
		assert_str(
			DebriefOutcome.words(_debrief(DebriefRules.Outcome.SUCCESS, [], {"p1": "deceased"}))
		)
		. is_empty()
	)


func test_a_day_row_shows_the_check_and_its_chance() -> void:
	var row: DebriefDayRow = auto_free(DebriefDayRow.new())
	row.show_day(0, CHAMBER)
	assert_str(DebriefParts.text_of(row, "Event")).is_equal("Buried chamber")
	assert_str(DebriefParts.text_of(row, "Check")).is_equal("Engineer check: Nadia, untrained")
	assert_str(DebriefParts.text_of(row, "Chance")).is_equal("5% chance")
	assert_str(DebriefParts.text_of(row, "Result")).is_equal("Failed: seriously hurt")
	var old: DebriefDayRow = auto_free(DebriefDayRow.new())
	old.show_day(1, DUST)
	assert_object(old.find_child("Chance", true, false)).is_null()
	var quiet: DebriefDayRow = auto_free(DebriefDayRow.new())
	quiet.show_day(2, {"event_id": "", "roller": "", "outcome": "quiet"})
	assert_object(quiet.find_child("Check", true, false)).is_null()


func test_every_word_is_real_in_both_languages() -> void:
	var keys: PackedStringArray = ["DEBRIEF_JOB_TURNED_BACK", "DEBRIEF_WORDS_TURNED_BACK"]
	for part: String in DebriefOutcome.NAMES:
		keys.append("DEBRIEF_JOB_" + part)
	for part: String in ["WELL", "SLOW", "HURT", "DEAD", "FAILED", "EARLY", "RESCUED"]:
		keys.append("DEBRIEF_WORDS_" + part)
	for part: String in ["FAILED", "EARLY", "RESCUED", "LOST"]:
		keys.append("DEBRIEF_VERDICT_" + part)
	for part: String in KitDef.Condition.keys():
		keys.append("DEBRIEF_WHY_" + part)
	for part: String in ["FINDING", "WASTED", "LIGHT", "SERIOUS", "CRITICAL", "MISSED"]:
		keys.append("DEBRIEF_RESULT_" + part)
	for key: String in keys:
		TranslationServer.set_locale("en")
		var english: String = TranslationServer.translate(key)
		TranslationServer.set_locale("pt_BR")
		assert_str(english).is_not_equal(key)
		assert_str(TranslationServer.translate(key)).is_not_equal(key).is_not_equal(english)
