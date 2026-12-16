## Tests that the Drone's summary card (2026-12-13) fits the minimum window (1280 x 720) in en
## and pt_BR with the real font: no text is clipped and every character has a glyph.
## Bible: docs/content/location-record.md section 4 (Step 3),
## technical-architecture.md#input-accessibility-and-localisation
extends GdUnitTestSuite

const Fixture := preload("res://tests/ui/gate_room_fixture.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const SLACK: float = 1.0
const WINDOW: Vector2 = Vector2(1280, 720)

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null
var _real_locale: String = ""


func after_test() -> void:
	SimClock.stop()
	if is_instance_valid(_holder):
		_holder.free()
	TranslationServer.set_locale(_real_locale)


func _build(locale: String) -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale(locale)
	var game: GameState = ProbeFixture.state()
	ProbeFixture.set_loss(game, 100)
	_simulation = ProbeFixture.simulation(game)
	SimClock.start(_simulation)
	_holder = Fixture.mount_view()
	add_child(_holder)
	_view = Fixture.view_of(_holder)
	_view.setup(_simulation)
	ProbeFixture.open(_simulation)
	SimClock.pause()
	_simulation.submit(LaunchDroneCommand.new())
	_view.get_drone_screen().cut_short()
	await get_tree().process_frame
	await get_tree().process_frame


func _assert_fits(root: Node, locale: String) -> void:
	for child: Node in root.get_children():
		_assert_fits(child, locale)
	if not root is Control or not (root as Control).is_visible_in_tree():
		return
	var text: String = ""
	var width: float = (root as Control).size.x
	if root is Label:
		text = (root as Label).tr((root as Label).text)
		if (root as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
			width = INF
	elif root is Button:
		text = (root as Button).tr((root as Button).text)
	if text.is_empty():
		return
	var control: Control = root as Control
	var font: Font = control.get_theme_font(&"font")
	var font_size: int = control.get_theme_font_size(&"font_size")
	for character: String in text:
		(
			assert_bool(font.has_char(character.unicode_at(0)))
			. override_failure_message("%s: no glyph for '%s'" % [locale, character])
			. is_true()
		)
	var needed: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	(
		assert_float(needed)
		. override_failure_message("%s: '%s' needs %d px, has %d" % [locale, text, needed, width])
		. is_less_equal(width + SLACK + 16.0)
	)


@warning_ignore("unused_parameter")
func test_the_summary_card_fits_in_both_locales(
	locale: String, test_parameters: Array = [["en"], ["pt_BR"]]  # gdlint: ignore=unused-argument
) -> void:
	await _build(locale)
	var screen: DroneScreen = _view.get_drone_screen()
	assert_int(screen.get_phase()).is_equal(DroneScreen.Phase.SUMMARY)
	var card: Control = screen.get_back_button().get_parent().get_parent() as Control
	var needed: Vector2 = card.get_combined_minimum_size()
	assert_float(needed.x).is_less_equal(WINDOW.x)
	assert_float(needed.y).is_less_equal(WINDOW.y)
	_assert_fits(card, locale)
