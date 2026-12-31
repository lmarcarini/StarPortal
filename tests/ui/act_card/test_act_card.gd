## Tests for the act card: act_completed shows it in both languages and holds the clock until
## its key closes it; the shell carries one over the frame.
## Bible: docs/content/act1-locations.md section 1
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null


func before_test() -> void:
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 8
	await scene_runner(_shell).await_input_processed()


func after_test() -> void:
	TranslationServer.set_locale("en")
	if is_instance_valid(_shell):
		_shell.free()
	GameStart.reset()


func test_it_shows_when_an_act_ends_and_holds_the_clock() -> void:
	var card: ActCard = _shell.find_child("ActCard", false, false) as ActCard
	assert_bool(card.visible).is_false()
	EventBus.act_completed.emit(1)
	assert_bool(card.visible).is_true()
	assert_int(card.z_index).is_equal(ShellLayout.OVERLAY_Z)
	assert_bool(ActCard.HOLD in SimClock.simulation.state.clock.holds).is_true()
	card.key.pressed.emit()
	assert_bool(card.visible).is_false()
	assert_bool(ActCard.HOLD in SimClock.simulation.state.clock.holds).is_false()


func test_its_words_are_real_in_both_languages() -> void:
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for key: String in ["ACT_CARD_1_TITLE", "ACT_CARD_1_BODY"]:
			assert_str(TranslationServer.translate(key)).is_not_equal(key)


## Act 1 has a picture of the first contact; an act without one shows words only.
func test_only_an_act_with_a_picture_shows_one() -> void:
	var card: ActCard = _shell.find_child("ActCard", false, false) as ActCard
	EventBus.act_completed.emit(1)
	assert_bool(card.picture.visible).is_true()
	assert_object(card.picture.texture).is_same(ActCard.PICTURES[Act1Rules.Contact.OTHERS])
	assert_vector(card.picture.custom_minimum_size).is_equal(Vector2(960, 432))
	FactionRules.meet(SimClock.simulation.state, Act1Rules.FIRST_PEOPLE)
	EventBus.act_completed.emit(1)
	assert_object(card.picture.texture).is_same(ActCard.PICTURES[Act1Rules.Contact.VOICE])
	SimClock.simulation.state.conversations.count[&"conv_ushen_meeting"] = 1
	EventBus.act_completed.emit(1)
	assert_object(card.picture.texture).is_same(ActCard.PICTURES[Act1Rules.Contact.FACE_TO_FACE])
	EventBus.act_completed.emit(2)
	assert_bool(card.picture.visible).is_false()
