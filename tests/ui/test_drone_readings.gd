## Tests for DroneReadings (M11-05): the headline of each outcome; the Camera's group lists the
## categories as the photo estimates them, a loss over the world raising its estimate; each
## fitted module gets a group, with its values and measured categories, or No reading; a lost
## Drone shows the Camera only; every line resolves in en and pt_BR.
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


func _titles(groups: Array[DroneReadings.Group]) -> Array[String]:
	var titles: Array[String] = []
	for group: DroneReadings.Group in groups:
		titles.append(group.title)
	return titles


func test_headlines() -> void:
	assert_str(DroneReadings.headline(DroneRules.Outcome.OK)).starts_with("Flight complete")
	assert_str(DroneReadings.headline(DroneRules.Outcome.FAILED)).starts_with("Flight failed")
	assert_str(DroneReadings.headline(DroneRules.Outcome.LOST)).contains("Cause unknown")


## The Camera lists the five visible categories and Operational; worked stone shows as
## Technological from the photo; Anomalous is unknown on this world.
func test_camera_group() -> void:
	var none: Array[int] = []
	var groups: Array[DroneReadings.Group] = DroneReadings.groups(
		_state, WORLD, DroneRules.Outcome.OK, none, none
	)
	assert_array(_titles(groups)).is_equal(["Camera"])
	var lines: PackedStringArray = groups[0].lines
	assert_int(lines.size()).is_equal(6)
	assert_str(lines[0]).starts_with("Environmental: ")
	var technological: String = ""
	for line: String in lines:
		if line.begins_with("Technological: "):
			technological = line
	assert_str(technological).starts_with("Technological: Low")
	assert_str(technological).ends_with("from photo")
	assert_bool(lines.has("Anomalous: unknown")).is_true()


## A loss over the world pointing at Anomalous makes it Low from the photo.
func test_a_loss_raises_the_camera_estimate() -> void:
	_state.probes.add_loss(WORLD, ThreatRules.Category.ANOMALOUS)
	var none: Array[int] = []
	var lines: PackedStringArray = (
		DroneReadings.groups(_state, WORLD, DroneRules.Outcome.OK, none, none)[0].lines
	)
	assert_bool(lines.has("Anomalous: Low, from photo")).is_true()


## Each fitted module has its group in Module order: values and measured levels, or No reading
## when the flight lost them; a lost Drone shows the Camera only.
func test_module_groups() -> void:
	var report: WorldReport = WorldReport.new()
	for fact: WorldReport.Fact in [
		WorldReport.Fact.TEMPERATURE, WorldReport.Fact.ATMOSPHERE, WorldReport.Fact.RADIATION
	]:
		report.raise(fact, WorldReport.Confidence.FAIR, &"drone", 0)
	_state.worlds.reports[WORLD] = report
	var fitted: Array[int] = [DroneRules.Module.SENSOR, DroneRules.Module.SPECTROMETER]
	var read: Array[int] = [DroneRules.Module.SENSOR]
	var groups: Array[DroneReadings.Group] = DroneReadings.groups(
		_state, WORLD, DroneRules.Outcome.FAILED, read, fitted
	)
	assert_array(_titles(groups)).is_equal(["Camera", "Atmospheric sensor", "Field spectrometer"])
	var facts: WorldFacts = WorldFactRules.facts_for_id(_state.galaxy, WORLD)
	assert_bool(groups[1].lines.has("Temperature: %d °C" % facts.temperature_c)).is_true()
	assert_str(groups[1].lines[groups[1].lines.size() - 1]).ends_with(", measured")
	assert_array(groups[2].lines).is_equal(["No reading: lost when the flight failed."])
	var lost: Array[DroneReadings.Group] = DroneReadings.groups(
		_state, WORLD, DroneRules.Outcome.LOST, read, fitted
	)
	assert_array(_titles(lost)).is_equal(["Camera"])


## Every key the readings use resolves in en and pt_BR.
func test_keys_resolve_in_both_locales() -> void:
	var keys: Array[StringName] = [
		&"DRONE_READINGS",
		&"DRONE_GROUP_CAMERA",
		&"DRONE_LINE_PHOTO",
		&"DRONE_LINE_CERTAIN",
		&"DRONE_LINE_UNKNOWN",
		&"DRONE_LINE_MEASURED",
		&"DRONE_LINE_VALUE",
		&"DRONE_LINE_NO_READING",
		&"DRONE_LEVEL_RANGE",
		&"DRONE_VIEW_WIDE",
		&"DRONE_VIEW_SKY",
		&"DRONE_VIEW_CLOSE",
	]
	keys.append_array(DroneReadings.MODULE_KEYS)
	keys.append_array(DroneReadings.OUTCOME_KEYS)
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for key: StringName in keys:
			(
				assert_str(String(TranslationServer.translate(key)))
				. override_failure_message("%s %s" % [locale, key])
				. is_not_equal(String(key))
			)
