## Tests for DroneReadings (2026-12-13): the headline of each outcome, and the photo's estimate
## of every category it shows something of (unknown categories left out), a loss over the world
## raising its estimate; every key resolves in en and pt_BR.
## Bible: docs/content/location-record.md section 4 (Steps 2 and 3)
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


## Worked stone shows as Technological from the photo; Anomalous, unknown on this world, is
## left out.
func test_lines() -> void:
	var lines: PackedStringArray = DroneReadings.lines(_state, WORLD)
	assert_int(lines.size()).is_greater(0)
	var technological: String = ""
	for line: String in lines:
		assert_str(line).not_contains("unknown")
		if line.begins_with("Technological: "):
			technological = line
	assert_str(technological).starts_with("Technological: Low")
	assert_str(technological).ends_with("from photo")


## A loss over the world pointing at Anomalous makes it Low from the photo.
func test_a_loss_raises_the_estimate() -> void:
	_state.probes.add_loss(WORLD, ThreatRules.Category.ANOMALOUS)
	assert_bool(DroneReadings.lines(_state, WORLD).has("Anomalous: Low, from photo")).is_true()


## Every key the screen uses resolves in en and pt_BR.
func test_keys_resolve_in_both_locales() -> void:
	var keys: Array[StringName] = [
		&"DRONE_LINE_PHOTO",
		&"DRONE_LINE_CERTAIN",
		&"DRONE_LINE_UNKNOWN",
		&"DRONE_LEVEL_RANGE",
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
