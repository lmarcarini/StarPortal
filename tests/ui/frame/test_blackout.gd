## The blackout on every station (owner, 2026-12-16): with no plant running the top bar shows
## NO POWER, the Base key is flagged and the others lose their light, the gate monitor is dead
## glass, and a pinned BLACKOUT card with no close key sits on the wire. All of it goes once
## a plant runs (the pre-M14-01 base, whose plant is on).
## Bible: docs/content/interface-reference.md section 4
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()
	GameStart.reset()


func _start(classic: bool) -> void:
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 5
	if classic:
		ClassicStart.use_in_shell()
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()
	await _runner.simulate_frames(2)


func _fresh_state(classic: bool) -> GameState:
	var balance: BalanceConfig = Registry.balance()
	var state: GameState = (
		ClassicStart.new_game(3, balance) if classic else GameState.new_game(3, balance)
	)
	var built: Result = GameSetup.build_new(state, GameDefs.from_registry(Registry))
	var simulation: Simulation = built.value
	return simulation.state


func test_the_fresh_base_is_a_blackout_and_the_classic_one_is_not() -> void:
	assert_str(String(PowerAlarm.of(_fresh_state(false)))).is_equal("blackout")
	assert_str(String(PowerAlarm.of(_fresh_state(true)))).is_equal("")


func test_the_blackout_card_is_pinned_and_opens_energy() -> void:
	var state: GameState = _fresh_state(false)
	var card: WireCardData = WireRules.blackout(state)
	assert_bool(card.dismissible).is_false()
	assert_str(String(card.severity)).is_equal(String(AlertEntry.ALARM))
	assert_str(String(card.actions[0].sub_tab)).is_equal(String(BaseSubTabs.ENERGY))
	assert_bool(WireRules.is_info_only(card)).is_false()
	var kinds: Array = WireRules.extra_cards(state).map(
		func(c: WireCardData) -> StringName: return c.kind
	)
	assert_bool(kinds.has(&"blackout")).is_true()
	var classic: Array = WireRules.extra_cards(_fresh_state(true)).map(
		func(c: WireCardData) -> StringName: return c.kind
	)
	assert_bool(classic.has(&"blackout")).is_false()


func test_the_frame_shows_the_blackout() -> void:
	await _start(false)
	var frame: Frame = _shell.frame
	assert_bool(frame.power_plate.visible).is_true()
	assert_str(String(frame.power_plate.get_alarm())).is_equal("blackout")
	assert_bool(frame.station_keys.is_blackout()).is_true()
	assert_bool(frame.station_keys.get_key(&"base").alarm).is_true()
	assert_bool(frame.station_keys.has_lamp(&"base")).is_true()
	assert_bool(frame.station_keys.get_key(&"gate").alarm).is_false()
	assert_bool(frame.gate_monitor.dead).is_true()
	var card: WireCard = frame.wire.card_of(&"blackout")
	assert_object(card).is_not_null()
	assert_int(card.get_keys().size()).is_equal(1)
	frame.power_plate.pressed.emit()
	await _runner.simulate_frames(2)
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("base")


func test_a_running_plant_clears_it() -> void:
	await _start(true)
	var frame: Frame = _shell.frame
	assert_bool(frame.power_plate.visible).is_false()
	assert_bool(frame.station_keys.is_blackout()).is_false()
	assert_bool(frame.gate_monitor.dead).is_false()
	assert_object(frame.wire.card_of(&"blackout")).is_null()
