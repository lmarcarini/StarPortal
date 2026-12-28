## Tests that field events are visible: each writes a Log line (title and success or failure
## text, naming who rolled), the check-in line says what the day brought, and the longest
## pt_BR field event line wraps onto at most three ruled lines of the Log book.
## Bible: docs/content/m3-beyond-the-ring.md section 4 (Risk model),
## technical-architecture.md#input-accessibility-and-localisation
extends GdUnitTestSuite

const NAME: String = "Maj. Ruth Adair"
const WORLD: StringName = &"world_stillwater"

var _holder: Control = null
var _real_locale: String = ""


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()


func after_test() -> void:
	SimClock.stop()
	if is_instance_valid(_holder):
		_holder.free()
	TranslationServer.set_locale(_real_locale)


func _args(event_id: StringName, outcome: String) -> Array:
	return [WORLD, event_id, outcome, NAME]


func test_field_event_writes_a_log_line() -> void:
	TranslationServer.set_locale("en")
	var entries: Array[LogEntry] = LogRules.entries_for(
		ExpeditionFieldDay.EVENT, _args(&"thin_ice", "light"), null, 5
	)
	assert_int(entries.size()).is_equal(1)
	assert_str(String(entries[0].kind)).is_equal("expedition")
	var line: String = ExpeditionLogText.line(entries[0].args, "STILLWATER")
	assert_str(line).is_equal("Thin ice: The ice broke under %s: a light injury." % NAME)
	var found: Array[LogEntry] = LogRules.entries_for(
		ExpeditionFieldDay.EVENT, _args(&"thin_ice", "finding"), null, 5
	)
	assert_str(ExpeditionLogText.line(found[0].args, "")).starts_with("Thin ice: The ice was")


func test_longest_pt_br_line_fits_a_log_row() -> void:
	TranslationServer.set_locale("pt_BR")
	var longest: Dictionary = {}
	var longest_line: String = ""
	for def: FieldEventDef in FieldEvents.all():
		for outcome: String in ["finding", FieldEventDef.SETBACK_NAMES[def.setback]]:
			var entry: LogEntry = (
				LogRules.entries_for(ExpeditionFieldDay.EVENT, _args(def.id, outcome), null, 5)[0]
			)
			var text: String = ExpeditionLogText.line(entry.args, "")
			if text.length() > longest_line.length():
				longest_line = text
				longest = entry.args
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var built: Result = GameSetup.build_new(ClassicStart.new_game(231, defs.balance), defs)
	var simulation: Simulation = built.value
	var entry: LogEntry = LogEntry.create(5, &"expedition", WORLD, longest)
	var line: LogBookLine = LogBookLine.of(entry, simulation.state)
	var width: float = LogBookPaint.text_width(LogBook.PAGE.size.x, line)
	line.lay_out(width)
	var words: String = "".join(line.words)
	print("longest pt_BR field event line: %d chars, %d ruled lines" % [words.length(), line.rows])
	assert_int(line.rows).is_less_equal(3)
	for i: int in line.words.size():
		assert_float(line.places[i].x + line.word_width(i) - 8.0).is_less_equal(width)


func test_departure_and_return_write_log_lines() -> void:
	TranslationServer.set_locale("en")
	var team: Array[String] = [NAME, "Dr Ana Reis"]
	var scientific: int = ExpeditionState.Purpose.SCIENTIFIC
	var sent: LogEntry = LogRules.entries_for(&"team_sent", [WORLD, scientific, team], null, 5)[0]
	assert_str(String(sent.world_id)).is_equal(String(WORLD))
	assert_str(sent.args["purpose"]).is_equal("scientific")
	assert_str(ExpeditionLogText.line(sent.args, "STILLWATER")).is_equal(
		"Scientific expedition under %s went through to STILLWATER: %s, Dr Ana Reis." % [NAME, NAME]
	)
	var salvage: int = ExpeditionState.Purpose.SALVAGE
	var returned: Array = [WORLD, salvage, true, team]
	var back: LogEntry = LogRules.entries_for(&"team_returned", returned, null, 9)[0]
	assert_bool(back.args["success"]).is_true()
	assert_array(LogEntry.validate_dict(back.to_dict())).is_empty()
	assert_str(ExpeditionLogText.line(back.args, "STILLWATER")).is_equal(
		"Salvage expedition under %s came home from STILLWATER: %s, Dr Ana Reis." % [NAME, NAME]
	)


## The Log names the injury the event actually caused: serious, or kept light by a medic.
func test_injury_line_follows_the_actual_severity() -> void:
	var cases: Array = [
		["en", "serious", "a serious injury"],
		["en", "critical", "a critical injury, one day to get them home"],
		["en", "light", "a serious injury, kept light by the medic"],
		["pt_BR", "serious", "um ferimento grave"],
		["pt_BR", "light", "um ferimento grave, mantido leve pelo médico"],
	]
	for case: Array in cases:
		var locale: String = case[0]
		var outcome: String = case[1]
		TranslationServer.set_locale(locale)
		var entry: LogEntry = (
			LogRules.entries_for(ExpeditionFieldDay.EVENT, _args(&"stalkers", outcome), null, 5)[0]
		)
		var line: String = ExpeditionLogText.line(entry.args, "")
		assert_str(line).ends_with(": %s." % case[2])
		var named: int = 0 if outcome == "critical" else 1
		assert_int(line.countn("grave") + line.countn("serious")).is_equal(named)


## A missed check-in, a rescue and a loss name the trip's purpose and leader from its departure
## (M9-07); the wire's TEAM HOME card carries the return line.
func test_trip_lines_name_purpose_and_leader() -> void:
	TranslationServer.set_locale("en")
	var state: GameState = ClassicStart.new_game(1, BalanceConfig.new())
	var team: Array[String] = [NAME, "Dr Ana Reis"]
	var survey: int = ExpeditionState.Purpose.SURVEY
	var sent: LogEntry = LogRules.entries_for(&"team_sent", [WORLD, survey, team], state, 5)[0]
	assert_str(sent.args["leader"]).is_equal(NAME)
	state.operations_log.entries.append(sent)
	var missed: LogEntry = LogRules.entries_for(&"team_distress", [WORLD], state, 9)[0]
	assert_str(missed.args["purpose"]).is_equal("survey")
	assert_str(missed.args["leader"]).is_equal(NAME)
	assert_str(ExpeditionLogText.line(missed.args, "STILLWATER")).starts_with(
		"T-1 (Survey, %s) missed its check-in from STILLWATER." % NAME
	)
	var lost: LogEntry = LogRules.entries_for(&"team_lost", [WORLD, "window"], state, 12)[0]
	assert_str(ExpeditionLogText.line(lost.args, "STILLWATER")).is_equal(
		"T-1 (Survey, %s) is lost on STILLWATER: the rescue window closed." % NAME
	)
	var bare: LogEntry = LogRules.entries_for(&"team_lost", [&"elsewhere", "window"], state, 13)[0]
	assert_str(ExpeditionLogText.line(bare.args, "X")).starts_with("T-1 is lost on X")
	var back: Array = [WORLD, survey, true, team]
	state.operations_log.entries.append(LogRules.entries_for(&"team_returned", back, state, 20)[0])
	state.clock.tick = 21
	var cards: Array = WireRules.extra_cards(state).filter(
		func(card: WireCardData) -> bool: return card.kind == &"team_returned"
	)
	assert_array(cards).has_size(1)
	var card: WireCardData = cards[0]
	assert_str(card.detail).contains("Survey expedition under %s came home" % NAME)


## With nobody of the check's profession on the team nobody rolled and nobody was hurt: the line
## says so, in every event that can hurt someone, instead of leaving a gap for the name.
func test_line_without_a_roller_names_the_team() -> void:
	var cases: Array = [["en", "the team", "nobody was hurt"], ["pt_BR", "a equipe", "ninguém"]]
	for case: Array in cases:
		var locale: String = case[0]
		var team: String = case[1]
		var unhurt: String = case[2]
		TranslationServer.set_locale(locale)
		for def: FieldEventDef in FieldEvents.all():
			if def.setback != FieldEventDef.Setback.SERIOUS:
				continue
			var line: String = ExpeditionLogText.field_event_line(
				{"event_id": String(def.id), "outcome": "serious", "name": ""}
			)
			assert_str(line.to_lower()).contains(team)
			assert_str(line).contains(unhurt)
	TranslationServer.set_locale("en")
	var chamber: Dictionary = {"event_id": "buried_chamber", "outcome": "serious", "name": ""}
	assert_str(ExpeditionLogText.field_event_line(chamber)).is_equal(
		"Buried chamber: The chamber roof came down on the team: nobody was hurt."
	)
	var spores: Dictionary = {"event_id": "spore_bloom", "outcome": "light", "name": ""}
	assert_str(ExpeditionLogText.field_event_line(spores)).contains(": The team breathed in")
