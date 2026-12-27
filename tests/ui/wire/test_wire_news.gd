## The wire's news line (owner, 2026-12-23): what only informs shares one slim line that leaves
## by itself, is told once and never becomes a card; an idle lab's card speaks for its finished
## research.
## Bible: docs/content/interface-reference.md section 4 (the wire)
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null


func before_test() -> void:
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 9
	ClassicStart.use_in_shell()
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()


func _wire() -> Wire:
	return _shell.frame.wire


func test_a_room_that_needs_nothing_is_news_and_is_told_once() -> void:
	var state: GameState = SimClock.simulation.state
	var room: RoomState = _finish_off(state, 1)[0]
	room.powered_on = true
	_shell.frame.alert_list.refresh()
	assert_bool(_has_kind(&"site_finished")).is_false()
	assert_array(_wire().get_news()).is_empty()
	state.clock.tick += 1
	EventBus.room_built.emit(room.id)
	assert_int(_wire().get_news().size()).is_equal(1)
	assert_str(_wire().get_news_line().get_text()).contains("Finished building")


func test_an_idle_lab_speaks_for_its_finished_research() -> void:
	var cards: Array[WireCardData] = []
	for kind: StringName in [&"research_done", &"new_research", &"lab_idle"]:
		var card: WireCardData = WireCardData.new()
		card.kind = kind
		card.severity = AlertEntry.WARN if kind == &"lab_idle" else AlertEntry.INFO
		cards.append(card)
	var digest: WireDigest = WireDigest.of(cards)
	assert_int(digest.cards.size()).is_equal(1)
	assert_str(String(digest.cards[0].kind)).is_equal("lab_idle")
	assert_array(digest.news).is_empty()
	assert_int(digest.read.size()).is_equal(2)
	digest = WireDigest.of(cards.slice(0, 2))
	assert_array(digest.cards).is_empty()
	assert_int(digest.news.size()).is_equal(2)


func test_new_research_dismissed_comes_back_with_a_new_project() -> void:
	var state: GameState = SimClock.simulation.state
	var reveal: Array[ResearchDef] = ResearchRules.newly_visible(state)
	assert_int(reveal.size()).is_greater(1)
	for def: ResearchDef in reveal.slice(0, -1):
		state.research.revealed.append(def.id)
	var fresh: WireCardData = WireRules.new_research(state)
	assert_object(fresh).is_not_null()
	_wire().press(fresh, WireCard.dismiss_action())
	state.clock.tick += 120
	_wire().refresh()
	assert_bool(_has_kind(&"new_research")).is_false()
	state.research.revealed.append(reveal[-1].id)
	_wire().refresh()
	assert_bool(_has_kind(&"new_research")).is_true()


func test_two_alignment_moves_in_one_tick_dismiss_apart() -> void:
	var state: GameState = SimClock.simulation.state
	state.worlds.statuses[&"world_x"] = WorldsState.WorldStatus.CONTACTED
	for faction: StringName in [&"faction_kindred", &"faction_ossar"]:
		state.operations_log.add(
			LogEntry.create(
				state.clock.tick,
				&"faction",
				&"",
				{"faction_id": String(faction), "reason": "alignment", "step": 2}
			)
		)
	EventBus.alignment_changed.emit(&"faction_ossar", 2, 1)
	var moves: Array[WireCardData] = _alignment_cards()
	assert_int(moves.size()).is_equal(2)
	var dismiss := WireAction.step(&"dismiss", &"dismiss", &"dismiss")
	_wire().press(moves[0], dismiss)
	var left: Array[WireCardData] = _alignment_cards()
	assert_int(left.size()).is_equal(1)
	assert_str(left[0].key()).is_equal(moves[1].key())


func _alignment_cards() -> Array[WireCardData]:
	var found: Array[WireCardData] = []
	for card: WireCardData in _wire().get_news():
		if card.kind == &"alignment_changed":
			found.append(card)
	return found


func _has_kind(kind: StringName) -> bool:
	var all: Array[WireCardData] = _wire().get_cards()
	all.append_array(_wire().get_news())
	return all.any(func(c: WireCardData) -> bool: return c.kind == kind)


func _finish_off(state: GameState, count: int) -> Array[RoomState]:
	var done: Array[RoomState] = []
	for room: RoomState in state.base.rooms:
		if room.def_id != StartingBase.CORRIDOR_DEF and done.size() < count:
			done.append(room)
	for person: PersonState in state.staff.people:
		person.room_id = done[0].id
	for room: RoomState in done:
		room.powered_on = false
		EventBus.room_built.emit(room.id)
	return done


func test_info_only_is_an_info_event_without_commands() -> void:
	var state: GameState = SimClock.simulation.state
	var report: WireCardData = _world_report_card(state)
	assert_bool(WireRules.is_info_only(report)).is_true()
	report.condition = true
	assert_bool(WireRules.is_info_only(report)).is_false()
	report.condition = false
	report.severity = AlertEntry.ALARM
	assert_bool(WireRules.is_info_only(report)).is_false()
	var offer: WireCardData = WireCardData.new()
	offer.kind = &"request_offered"
	offer.actions = WireActions.request(1)
	assert_bool(WireRules.is_info_only(offer)).is_false()
	var candidate: WireCardData = WireCardData.new()
	candidate.kind = &"candidate_waiting"
	candidate.actions = WireActions.candidate()
	assert_bool(WireRules.is_info_only(candidate)).is_false()


func test_the_news_line_leaves_by_itself_but_not_while_paused() -> void:
	var state: GameState = SimClock.simulation.state
	var report: WireCardData = _world_report_card(state)
	var wire: Wire = _wire()
	wire.refresh()
	assert_float(wire.seconds_left(report)).is_equal_approx(Wire.INFO_SECONDS, 0.01)
	assert_object(wire.card_of(&"world_reported")).is_null()
	state.clock.is_paused = true
	wire.run_timers(Wire.INFO_SECONDS + 1.0)
	assert_bool(wire.get_news_line().visible).is_true()
	state.clock.is_paused = false
	wire.run_timers(Wire.INFO_SECONDS * 0.5)
	assert_float(wire.get_news_line().get_drain()).is_equal_approx(0.5, 0.01)
	wire.run_timers(Wire.INFO_SECONDS)
	assert_bool(wire.get_news_line().visible).is_false()
	assert_bool(_has_kind(&"world_reported")).is_false()


func test_news_shares_one_line_and_its_key_goes_there() -> void:
	var state: GameState = SimClock.simulation.state
	_world_report_card(state)
	state.clock.tick += 1
	_world_report_card(state)
	_wire().refresh()
	assert_str(_wire().get_news_line().get_text()).ends_with("+1")
	_wire().get_news_line().get_keys()[0].pressed.emit()
	assert_bool(_wire().get_news_line().visible).is_false()


func test_news_from_before_a_load_is_not_repeated() -> void:
	_world_report_card(SimClock.simulation.state)
	_wire().bind(SimClock.simulation, _shell.frame.alert_list)
	assert_array(_wire().get_news()).is_empty()


func _world_report_card(state: GameState) -> WireCardData:
	var details: Dictionary = {"reason": "world_report", "amount_k": 120}
	state.operations_log.entries.append(
		LogEntry.create(state.clock.tick, &"committee", &"sill", details)
	)
	return WireRules.world_reports(state)[0]


## Owner playtest 2026-12-27: "Not now (on_expedition)" is the code, not words.
func test_a_refusal_never_shows_its_code() -> void:
	assert_str(WireText.refusal(StaffRules.ON_EXPEDITION)).is_equal("Out with a team.")
	assert_str(WireText.refusal(&"some_new_code")).is_equal("Not now.")
