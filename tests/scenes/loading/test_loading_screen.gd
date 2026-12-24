## The loading screen: a tip in both languages that gives nothing of the story away, never the
## same twice in a row; the light that runs round the gate; and a saved game opened under it.
## Bible: docs/bible/art-and-audio.md#ui-and-typography
extends GdUnitTestSuite

## Words that belong to the story: peoples, groups and what waits behind the Ring.
const SPOILERS: Array[String] = [
	"kindred",
	"ossar",
	"halvane",
	"murmur",
	"anteri",
	"halcyon",
	"dravian",
	"alien",
	"alien\u00edgena",
	"incursion",
	"incurs\u00e3o",
	"spine",
	"keystone",
	"stillwater",
]


func test_every_tip_has_words_in_both_languages_and_no_spoiler() -> void:
	var was: String = TranslationServer.get_locale()
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for key: StringName in LoadingTips.keys():
			var words: String = tr(key)
			assert_str(words).is_not_equal(String(key))
			for spoiler: String in SPOILERS:
				assert_str(words.to_lower()).not_contains(spoiler)
	TranslationServer.set_locale(was)


func test_the_next_load_shows_another_tip() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var last: StringName = &""
	for _load: int in 60:
		var tip: StringName = LoadingTips.pick(rng, last)
		assert_bool(tip in LoadingTips.keys()).is_true()
		assert_str(String(tip)).is_not_equal(String(last))
		last = tip


func test_the_tip_is_left_of_the_gate_in_the_bottom_right_corner() -> void:
	var screen := LoadingScreen.new()
	add_child(screen)
	await get_tree().process_frame
	assert_str(screen.tip.text).is_not_empty()
	assert_float(screen.tip.get_rect().end.x).is_less(screen.gate.position.x)
	assert_float(screen.gate.get_rect().get_center().x).is_greater(screen.size.x * 0.75)
	assert_float(screen.gate.get_rect().get_center().y).is_greater(screen.size.y * 0.75)
	screen.free()


func test_the_light_goes_round_and_does_not_jump_after_a_long_frame() -> void:
	var gate := LoadingGate.new()
	gate.advance(0.02)
	assert_float(gate.phase()).is_equal_approx(0.02 * LoadingGate.LAMPS_PER_SECOND, 0.001)
	var before: float = gate.phase()
	gate.advance(3.0)
	var longest: float = LoadingGate.MAX_STEP * LoadingGate.LAMPS_PER_SECOND
	assert_float(gate.phase() - before).is_equal_approx(longest, 0.001)
	for _step: int in 200:
		gate.advance(0.05)
	assert_float(gate.phase()).is_between(0.0, float(RingLook.SEALS))
	gate.free()


func test_the_loader_is_the_menus_way_into_a_saved_game() -> void:
	var scene := load(MainMenu.LOADER_SCENE) as PackedScene
	var loader := scene.instantiate() as GameLoader
	assert_object(loader).is_not_null()
	loader.loads = false
	add_child(loader)
	assert_object(loader.screen.gate).is_not_null()
	loader.free()


func test_a_saved_game_opens_under_the_screen_which_then_leaves() -> void:
	var state := GameState.new_game(5, Registry.balance())
	GameSetup.build_new(state, GameDefs.from_registry(Registry))
	GameStart.start_slot(&"slot", state)
	GameStart.failure = &""
	var was: Node = get_tree().current_scene
	var loader := GameLoader.new()
	add_child(loader)
	var waited: int = 0
	while is_instance_valid(loader) and waited < 1200:
		waited += 1
		await get_tree().process_frame
	assert_bool(is_instance_valid(loader)).is_false()
	var shell: Node = get_tree().current_scene
	assert_object(shell).is_not_same(was)
	assert_int(shell.process_mode).is_equal(Node.PROCESS_MODE_INHERIT)
	assert_object(SimClock.simulation).is_not_null()
	assert_bool(Audio.follow_sim_clock).is_true()
	get_tree().current_scene = was
	shell.free()
	GameStart.reset()
