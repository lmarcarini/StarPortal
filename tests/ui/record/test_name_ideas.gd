## Tests for the names the SUGGEST key offers and the rule that asks for a name: ideas fit the
## biome, each press gives another, names in use are skipped, and all of them can be saved.
## Bible: docs/content/location-record.md section 1
extends GdUnitTestSuite

const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const WORLD: StringName = ProbeFixture.WORLD_ID

var _state: GameState = null
var _real_locale: String = ""


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_state = ProbeFixture.state()


func after_test() -> void:
	TranslationServer.set_locale(_real_locale)


func _ideas() -> Array[String]:
	var found: Array[String] = []
	for press: int in NameIdeas.PER_LIST:
		found.append(NameIdeas.idea(_state, WORLD, press))
	return found


func test_each_press_gives_another_name_until_all_are_taken() -> void:
	var seen: Dictionary[String, bool] = {}
	for text: String in _ideas():
		seen[text] = true
	assert_int(seen.size()).is_equal(NameIdeas.PER_LIST)
	var first: String = NameIdeas.idea(_state, WORLD, 0)
	_state.worlds.names[&"other"] = first
	assert_array(_ideas()).not_contains([first])
	for text: String in seen:
		_state.worlds.names[StringName(text)] = text
	assert_str(NameIdeas.idea(_state, WORLD, 0)).ends_with(AddressCode.of_world(WORLD, _state))


func test_ideas_follow_the_biome_once_on_file() -> void:
	var general: Array[String] = _ideas()
	assert_array(general).contains([tr("NAME_IDEA_ANY_1")])
	DroneFlightEffects.photograph(_state, WORLD, [])
	assert_array(_ideas()).not_contains([tr("NAME_IDEA_ANY_1")])


func test_every_idea_is_a_good_name_in_both_languages() -> void:
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for list: String in NameIdeas.BIOMES + ([NameIdeas.ANY] as Array[String]):
			for index: int in NameIdeas.PER_LIST:
				var key: String = "NAME_IDEA_%s_%d" % [list, index + 1]
				var text: String = TranslationServer.translate(key)
				assert_str(text).is_not_equal(key)
				assert_array(WorldNames.name_errors(text)).is_empty()
				# Room for the address code when every name is taken.
				assert_int(text.length()).is_less(WorldNames.MAX_LENGTH - 8)


func test_only_a_known_unnamed_world_needs_a_name() -> void:
	assert_bool(WorldNames.needs_name(_state, &"nowhere")).is_false()
	assert_bool(WorldNames.needs_name(_state, _state.galaxy.home().id)).is_false()
	WorldProgress.raise_status(_state, WORLD, WorldsState.WorldStatus.PROBED)
	assert_bool(WorldNames.needs_name(_state, WORLD)).is_true()
	_state.worlds.names[WORLD] = "Verdant"
	assert_bool(WorldNames.needs_name(_state, WORLD)).is_false()
