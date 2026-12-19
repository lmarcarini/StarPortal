## Tests for reports to the government (M11-07, ReportRules and ReportWorldCommand): a finding
## pays its full value once on file (Measured or better, M18); what an older save paid at a lower
## step pays the rest once; the Drone's three facts pay nothing; the one threat level pays once a
## Survey learns it; the first location with a kind pays x2, each further one 20% less down to
## 40%; findings exist only when present; retrievables and addresses pay in full; the command
## pays at once, records what it paid, posts world_reported (Log line, wire card) and refuses
## when there is nothing new.
## Bible: docs/content/m18-simple-record.md section 5; location-record.md section 6
extends GdUnitTestSuite

const DialFixture := preload("res://tests/gate/dial_fixture.gd")
const F := WorldReport.Fact
const C := WorldReport.Confidence
const W := DialFixture.OPEN_ID

var _game: GameState = null


func before_test() -> void:
	_game = DialFixture.state()
	WorldProgress.raise_status(_game, W, WorldsState.WorldStatus.LOCKED)
	_game.events.drain()


func _raise(fact: WorldReport.Fact, confidence: WorldReport.Confidence) -> void:
	WorldProgress.raise_fact(_game, WorldProgress.FactChange.create(W, fact, confidence, &"drone"))


func _line(finding_id: String) -> ReportRules.Line:
	for line: ReportRules.Line in ReportRules.due(_game, W):
		if line.finding.id == finding_id:
			return line
	return null


func _report() -> void:
	var command := ReportWorldCommand.create(W)
	assert_bool(command.validate(_game).is_ok).is_true()
	command.apply(_game)


func _paid(kind: String, world: StringName) -> void:
	var paid := ReportedFindings.Paid.new()
	paid.kind = kind
	paid.percent = 10
	paid.rate = 100
	_game.worlds.reported.record(world, "terrain", paid)


## Terrain is $20k: Estimated pays nothing; Measured pays it all at x2 (first of its kind);
## Confirmed adds nothing.
func test_full_value_once_on_file() -> void:
	assert_object(_line("terrain")).is_null()
	_raise(F.TERRAIN, C.POOR)
	assert_object(_line("terrain")).is_null()
	_raise(F.TERRAIN, C.FAIR)
	assert_int(_line("terrain").rate).is_equal(200)
	assert_int(_line("terrain").amount_k).is_equal(40)
	_report()
	_raise(F.TERRAIN, C.GOOD)
	assert_object(_line("terrain")).is_null()


## A finding an older save paid at 10% pays the rest once, at the rate it was paid at.
func test_old_partial_payment_pays_the_rest() -> void:
	var paid := ReportedFindings.Paid.new()
	paid.kind = "terrain:x"
	paid.percent = 10
	paid.rate = 100
	_game.worlds.reported.record(W, "terrain", paid)
	_raise(F.TERRAIN, C.FAIR)
	assert_int(_line("terrain").amount_k).is_equal(20 - 2)


## Biome (CLIMATE), atmosphere and temperature pay nothing, whatever the knowledge.
func test_drone_facts_pay_nothing() -> void:
	for fact: WorldReport.Fact in DroneFlightEffects.DRONE_FACTS:
		_raise(fact, C.GOOD)
	assert_array(ReportRules.due(_game, W)).is_empty()


## The one threat level is one $200k finding, paid once a Survey confirms it; an old photo
## estimate of the threat pays nothing.
func test_threat_level_is_one_finding() -> void:
	_raise(F.THREAT, C.POOR)
	_raise(F.THREAT_HOSTILE, C.GOOD)
	assert_object(_line(ReportRules.THREAT_LEVEL)).is_null()
	assert_object(_line("threat_hostile")).is_null()
	var facts: WorldFacts = WorldFactRules.facts_for_id(_game.galaxy, W)
	WorldProgress.raise_threat_good(_game, W, &"team", facts)
	var line: ReportRules.Line = _line(ReportRules.THREAT_LEVEL)
	assert_int(line.amount_k).is_equal(400)
	assert_int(ReportRules.due(_game, W).size()).is_equal(1)


## The first world with a kind pays 200%; then 80%, 60%, 40%, and never below 40%.
func test_first_of_a_kind_and_repeats() -> void:
	var kind: String = "terrain:flat"
	var expected: Array[int] = [200, 80, 60, 40, 40]
	for index: int in expected.size():
		assert_int(ReportRules.rate_for(_game, kind, W)).is_equal(expected[index])
		_paid(kind, StringName("world_other_%d" % index))
	assert_int(ReportRules.rate_for(_game, "terrain:broken", W)).is_equal(200)


## The rate is fixed when a finding is first reported: a later report keeps it.
func test_rate_is_kept_on_re_report() -> void:
	_raise(F.GRAVITY, C.FAIR)
	_report()
	_game.worlds.reported.paid_of(W, "gravity").percent = 50
	var paid := ReportedFindings.Paid.new()
	paid.kind = "gravity"
	paid.percent = 100
	paid.rate = 100
	_game.worlds.reported.record(&"world_elsewhere", "gravity", paid)
	assert_int(_line("gravity").rate).is_equal(200)


## Findings exist only when present: no water finding on a dry world, no plants without plants.
func test_findings_only_when_present() -> void:
	var facts: WorldFacts = WorldFactRules.facts_for_id(_game.galaxy, W)
	for fact: WorldReport.Fact in [F.WATER, F.PLANTS, F.MINERALS]:
		_raise(fact, C.FAIR)
	for pair: Array in [[F.WATER, "water"], [F.PLANTS, "plants"], [F.MINERALS, "minerals"]]:
		var fact: WorldReport.Fact = pair[0]
		var finding_id: String = pair[1]
		var present: bool = ReportRules.is_present(facts, fact)
		assert_bool(_line(finding_id) != null).is_equal(present)


## A copied far log (an address) pays in full.
func test_address_pays_in_full() -> void:
	_game.worlds.logs_copied[W] = true
	assert_int(_line("address").amount_k).is_equal(200)


## The command pays at once, posts world_reported and budget_changed, and refuses a second
## report with nothing new; an unknown world is refused.
func test_command_pays_and_posts() -> void:
	assert_str(ReportWorldCommand.create(W).validate(_game).error_code).is_equal(
		"nothing_to_report"
	)
	_raise(F.TERRAIN, C.GOOD)
	_raise(F.GRAVITY, C.FAIR)
	var total: int = ReportRules.total_k(ReportRules.due(_game, W))
	assert_int(total).is_equal(40 + 60)
	var funds: int = _game.budget.funds_k
	_game.events.drain()
	_report()
	assert_int(_game.budget.funds_k).is_equal(funds + total)
	var events: Array[SimEvent] = _game.events.drain()
	assert_str(events[0].name).is_equal(&"world_reported")
	assert_array(events[0].args).is_equal([W, total, 2])
	assert_str(ReportWorldCommand.create(W).validate(_game).error_code).is_equal(
		"nothing_to_report"
	)
	assert_str(ReportWorldCommand.create(&"world_nowhere").validate(_game).error_code).is_equal(
		"unknown_world"
	)


## The command round-trips through to_dict and the factory.
func test_command_round_trip() -> void:
	var data: Dictionary = ReportWorldCommand.create(W).to_dict()
	var rebuilt: Result = CommandFactory.from_dict(data)
	assert_bool(rebuilt.is_ok).is_true()
	var command: ReportWorldCommand = rebuilt.value
	assert_str(String(command.world_id)).is_equal(String(W))
	assert_bool(ReportWorldCommand.from_dict({}).is_ok).is_false()


## world_reported writes a committee Log line on the world, and the wire shows a card for it.
func test_log_line_and_wire_card() -> void:
	var real_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var entries: Array[LogEntry] = LogRules.entries_for(&"world_reported", [W, 340, 9], _game, 5)
	assert_int(entries.size()).is_equal(1)
	assert_str(String(entries[0].world_id)).is_equal(String(W))
	_game.operations_log.add(entries[0])
	var line: String = ArchiveLogRow.line_for(entries[0], _game)
	assert_str(line).contains("$340k")
	assert_str(line).contains("9 findings")
	_game.clock.tick = 5
	var cards: Array[WireCardData] = WireRules.world_reports(_game)
	assert_int(cards.size()).is_equal(1)
	assert_str(cards[0].detail).ends_with("$340k")
	TranslationServer.set_locale(real_locale)


## Workable minerals (M12-02) pay their +100 once on file, only where there are minerals.
func test_workable_minerals_pay_with_minerals_only() -> void:
	var facts: WorldFacts = WorldFactRules.facts_for_id(_game.galaxy, W)
	_raise(F.WORKABLE, C.GOOD)
	var line: ReportRules.Line = _line("minerals_workable")
	assert_bool(line != null).is_equal(facts.minerals != WorldDef.Amount.NONE)
	if line != null:
		assert_int(line.amount_k).is_equal(ReportRules.value_k(100, 100, line.rate))
	facts.minerals = WorldDef.Amount.LOW
	assert_bool(ReportRules.is_present(facts, F.WORKABLE)).is_true()
	facts.minerals = WorldDef.Amount.NONE
	assert_bool(ReportRules.is_present(facts, F.WORKABLE)).is_false()
