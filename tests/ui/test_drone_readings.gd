## Tests for DroneReadings (2026-12-13; M18-06): the headline of each outcome, and the Drone's
## three facts (Biome, Temperature, Atmosphere), "—" until on file; every key resolves in en and
## pt_BR.
## Bible: docs/content/m18-simple-record.md section 1
extends GdUnitTestSuite

const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const WORLD := ProbeFixture.WORLD_ID

var _real_locale: String = ""
var _state: GameState


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_state = ProbeFixture.state()


func after_test() -> void:
	TranslationServer.set_locale(_real_locale)


func test_headlines() -> void:
	assert_str(DroneReadings.headline(DroneRules.Outcome.OK)).starts_with("The Drone is back")
	assert_str(DroneReadings.headline(DroneRules.Outcome.LOST)).contains("Cause unknown")


## The three facts, "—" until the Drone has flown, then their values.
func test_lines() -> void:
	var lines: PackedStringArray = DroneReadings.lines(_state, WORLD)
	assert_array(Array(lines)).is_equal(["Biome: —", "Temperature: —", "Atmosphere: —"])
	var report := WorldReport.new()
	for fact: WorldReport.Fact in DroneFlightEffects.DRONE_FACTS:
		report.raise(fact, WorldReport.Confidence.FAIR, &"drone", 1)
	_state.worlds.reports[WORLD] = report
	for line: String in DroneReadings.lines(_state, WORLD):
		assert_str(line).not_contains("—")


## Every key the screen uses resolves in en and pt_BR.
func test_keys_resolve_in_both_locales() -> void:
	var keys: Array[StringName] = [
		&"DRONE_RETURN",
		&"DRONE_BACK",
		&"MOTH_SIGNAL_LOST",
		&"DRONE_LOST_HAZARD",
	]
	keys.append_array(DroneReadings.OUTCOME_KEYS)
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for key: StringName in keys:
			(
				assert_str(TranslationServer.translate(key))
				. override_failure_message("%s missing in %s" % [key, locale])
				. is_not_equal(String(key))
			)


## The papers the photo releases are named on the summary, even when the clock runs on before it
## shows; a later flight, which releases none, names none.
func test_papers() -> void:
	var def := DocumentDef.new()
	def.id = &"doc_test"
	def.title_key = &"DOC_MILESTONE_LETTER_TITLE"
	def.arrival = DocumentDef.Arrival.ON_FIRST_LOCK
	def.arrival_world_id = WORLD
	_state.document_defs = [def]
	assert_str(DroneReadings.papers(_state, WORLD)).is_empty()
	DroneFlightEffects.photograph(_state, WORLD, _state.document_defs)
	_state.clock.tick += 30
	assert_str(DroneReadings.papers(_state, WORLD)).contains(DocumentText.title(def))
	DroneFlightEffects.photograph(_state, WORLD, _state.document_defs)
	assert_str(DroneReadings.papers(_state, WORLD)).is_empty()
