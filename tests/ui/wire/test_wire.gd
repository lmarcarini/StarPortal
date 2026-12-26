## The wire (M4.10-02): every old alert kind has a card; cards carry the command the old
## screens sent and show a refusal as the key's hover reason; three show, the most pressing
## first, and the +N key opens the rest (news: test_wire_news.gd); every card can be
## dismissed from its corner key (a condition card stays hidden while its cause holds and
## returns once it has cleared), condition cards go with their cause; it never pauses; keys are
## in the focus ring.
## Bible: docs/content/interface-rethink.md sections 3 and 6
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"
## Every kind AlertRules (and the alert list) can raise.
const OLD_KINDS: Array[StringName] = [
	&"funds_red",
	&"lab_idle",
	&"no_way_in",
	&"team_waiting",
	&"research_done",
	&"staff_unassigned",
	&"candidate_waiting",
	&"request_due",
	&"mission_order_failed",
	&"team_overdue",
	&"incursion",
	&"bankruptcy_countdown",
	&"artefact_at_gate",
	&"artefact_hazard",
	&"site_finished",
	&"rescue",
]

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null


func before_test() -> void:
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 9
	ClassicStart.use_in_shell()
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()
	# The Office still has the bars; the Ring overlay has tests/ui/ring/.
	_shell.view_switcher.show_station(&"office")
	await _runner.simulate_frames(2)


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()


func _wire() -> Wire:
	return _shell.frame.wire


func test_every_old_alert_kind_has_a_card_with_a_title_and_keys() -> void:
	var state: GameState = SimClock.simulation.state
	for kind: StringName in OLD_KINDS:
		var entry: AlertEntry = AlertEntry.create(kind, AlertEntry.INFO, ViewSwitcher.BASE, 0)
		var card: WireCardData = WireRules.from_alert(state, entry)
		assert_bool(WireRules.ICONS.has(kind)).override_failure_message(kind).is_true()
		assert_str(tr(card.title_key)).override_failure_message(kind).is_not_equal(
			String(card.title_key)
		)
		assert_int(tr(card.title_key).split(" ").size()).is_less_equal(2)
		assert_array(card.actions).override_failure_message(kind).is_not_empty()


func test_a_candidate_card_opens_the_candidates_sub_tab() -> void:
	var keys: Array[WireAction] = WireActions.candidate()
	assert_str(String(keys[0].view_id)).is_equal(String(ViewSwitcher.OFFICE))
	assert_str(String(keys[0].sub_tab)).is_equal("candidates")
	assert_object(keys[0].command).is_null()


func test_one_candidate_card_counts_every_candidate() -> void:
	var state: GameState = SimClock.simulation.state
	var count: int = state.recruitment.candidates.size()
	var cards: int = 0
	for entry: AlertEntry in AlertRules.current(state):
		cards += 1 if entry.kind == &"candidate_waiting" else 0
	assert_int(cards).is_equal(1 if count > 0 else 0)


func test_a_refused_key_is_greyed_with_its_reason() -> void:
	var state: GameState = SimClock.simulation.state
	var data: WireCardData = WireCardData.new()
	data.kind = &"request_offered"
	data.actions = WireActions.request(999)
	var card: WireCard = auto_free(WireCard.new())
	add_child(card)
	card.show_card(data, state, false)
	var accept: RefKey = card.get_keys()[0]
	assert_bool(accept.disabled).is_true()


func test_three_show_and_the_stack_opens_the_rest() -> void:
	var state: GameState = SimClock.simulation.state
	for uid: int in range(6):
		_offer(state, 900 + uid)
	_wire().refresh()
	var total: int = _wire().get_cards().size()
	assert_int(total).is_greater(Wire.OPEN_VISIBLE)
	assert_int(_wire().get_card_nodes().size()).is_equal(Wire.VISIBLE)
	assert_str(_wire().get_stack().label).is_equal("+%d" % (total - Wire.VISIBLE))
	_wire().get_stack().pressed.emit()
	assert_int(_wire().get_card_nodes().size()).is_equal(Wire.OPEN_VISIBLE)
	_wire().get_stack().pressed.emit()
	assert_int(_wire().get_card_nodes().size()).is_equal(Wire.VISIBLE)


func test_with_no_card_waiting_the_stack_opens_the_log() -> void:
	for card: WireCardData in _wire().get_cards():
		_wire().press(card, WireCard.dismiss_action())
	var opened: Array[bool] = [false]
	_shell.frame.log_requested.connect(func() -> void: opened[0] = true)
	_wire().get_stack().pressed.emit()
	assert_bool(opened[0]).is_true()


func test_the_most_pressing_card_comes_first() -> void:
	var state: GameState = SimClock.simulation.state
	for person: PersonState in state.staff.people:
		person.room_id = &""
	state.gate.incoming_faction = &"faction_kindred"
	state.budget.funds_k = -50
	_shell.frame.alert_list.refresh()
	var kinds: Array = _wire().get_cards().map(func(c: WireCardData) -> StringName: return c.kind)
	assert_int(kinds.find(&"funds_red")).is_equal(0)
	assert_int(kinds.find(&"incoming_call")).is_less(kinds.find(&"staff_unassigned"))


func test_event_cards_dismiss_and_condition_cards_follow_their_cause() -> void:
	var state: GameState = SimClock.simulation.state
	_finish_off(state, 1)
	var site: WireCard = _wire().card_of(&"site_finished")
	assert_object(site).is_not_null()
	var dismiss: RefKey = site.get_keys().back()
	dismiss.pressed.emit()
	await _runner.simulate_frames(1)
	assert_object(_wire().card_of(&"site_finished")).is_null()
	state.budget.funds_k = -50
	_shell.frame.alert_list.refresh()
	assert_object(_wire().card_of(&"funds_red")).is_not_null()
	state.budget.funds_k = 100
	_shell.frame.alert_list.refresh()
	assert_object(_wire().card_of(&"funds_red")).is_null()


func test_rooms_that_need_hands_share_one_card_dismissed_at_once() -> void:
	_finish_off(SimClock.simulation.state, 2)
	var site: WireCard = _wire().card_of(&"site_finished")
	assert_int(site.get_data().group.size()).is_equal(2)
	var close: RefKey = site.get_keys().back()
	close.pressed.emit()
	assert_bool(_has_kind(&"site_finished")).is_false()
	assert_array(_wire().get_news()).is_empty()


func test_every_card_has_a_corner_dismiss_key() -> void:
	SimClock.simulation.state.budget.funds_k = -50
	_shell.frame.alert_list.refresh()
	assert_array(_wire().get_card_nodes()).is_not_empty()
	for card: WireCard in _wire().get_card_nodes():
		var close: RefKey = card.get_keys().back()
		assert_str(String(close.name)).is_equal("dismiss")
		assert_vector(close.size).is_equal(WireCard.CLOSE)


func test_a_dismissed_condition_stays_hidden_while_it_holds() -> void:
	var state: GameState = SimClock.simulation.state
	state.budget.funds_k = -50
	_shell.frame.alert_list.refresh()
	var close: RefKey = _wire().card_of(&"funds_red").get_keys().back()
	close.pressed.emit()
	await _runner.simulate_frames(1)
	assert_object(_wire().card_of(&"funds_red")).is_null()
	state.clock.tick += 120
	_shell.frame.alert_list.refresh()
	assert_object(_wire().card_of(&"funds_red")).is_null()
	state.budget.funds_k = 100
	_shell.frame.alert_list.refresh()
	state.budget.funds_k = -50
	_shell.frame.alert_list.refresh()
	assert_object(_wire().card_of(&"funds_red")).is_not_null()


func test_it_never_pauses_and_keys_are_in_the_focus_ring() -> void:
	SimClock.resume()
	SimClock.simulation.state.budget.funds_k = -50
	_shell.frame.alert_list.refresh()
	assert_bool(SimClock.simulation.state.clock.is_paused).is_false()
	var keys: Array[Button] = _wire().get_keys()
	assert_array(keys).is_not_empty()
	var ring: Array[Button] = _shell.frame.get_focus_buttons([])
	for key: Button in keys:
		assert_bool(ring.has(key)).is_true()
	SimClock.pause()


func test_go_to_opens_the_cause() -> void:
	SimClock.simulation.state.budget.funds_k = -50
	_shell.frame.alert_list.refresh()
	var red: WireCard = _wire().card_of(&"funds_red")
	red.get_keys()[0].pressed.emit()
	await _runner.simulate_frames(2)
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("command")


func _has_kind(kind: StringName) -> bool:
	var all: Array[WireCardData] = _wire().get_cards()
	all.append_array(_wire().get_news())
	return all.any(func(c: WireCardData) -> bool: return c.kind == kind)


## Offers request [param uid] of an id no content has.
func _offer(state: GameState, uid: int) -> void:
	var record: RequestRecord = RequestRecord.new()
	record.uid = uid
	record.request = &"request_test"
	record.state = RequestRecord.RequestState.OFFERED
	record.offered_tick = state.clock.tick
	state.requests.items.append(record)


## Finishes [param count] switched off rooms and returns them.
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


## Info-only cards (owner, 2026-12-16): events of info severity whose keys only go somewhere.
## The news line drains and leaves after INFO_SECONDS of running time, not while paused.
## Puts a paid world report in the Log now and returns its card.


## Papers the game releases by itself wait on one card until read; one a team brings does not (its
## report says so).
func test_released_papers_have_one_card_until_read() -> void:
	var state: GameState = SimClock.simulation.state
	assert_object(WireRules.new_papers(state)).is_null()
	state.archive.received.append(&"doc_mark_stillwater")
	assert_object(WireRules.new_papers(state)).is_null()
	state.archive.received.append(&"doc_lintel_note")
	var card: WireCardData = WireRules.new_papers(state)
	var one: String = card.key()
	assert_str(card.detail).is_not_empty().not_contains("DOC_")
	assert_bool(WireRules.is_info_only(card)).is_false()
	assert_str(String(card.actions[0].view_id)).is_equal(String(ViewSwitcher.ARCHIVE))
	state.archive.received.append(&"doc_lintel_rubbing")
	card = WireRules.new_papers(state)
	assert_str(card.detail).contains("2")
	# Another arrival is another cause: a dismissed card comes back.
	assert_str(card.key()).is_not_equal(one)
	for id: StringName in [&"doc_lintel_note", &"doc_lintel_rubbing"]:
		MarkDocumentReadCommand.create(id).apply(state)
	assert_object(WireRules.new_papers(state)).is_null()


## Act 1 playtest: the card said "8 candidates" after people were hired.
func test_the_candidate_count_follows_the_state() -> void:
	var state: GameState = SimClock.simulation.state
	state.recruitment.candidates.resize(1)
	_wire().refresh()
	var data: WireCardData = _wire().card_of(&"candidate_waiting").get_data()
	assert_str(WireLine.of(data, state)).is_equal("1 candidates available")
	state.recruitment.candidates.append(state.recruitment.candidates[0])
	EventBus.candidates_changed.emit()
	var line: String = _wire().card_of(&"candidate_waiting").get("_line")
	assert_str(line).is_equal("2 candidates available")


## Act 1 playtest: LAB IDLE stayed after a project was started with the clock stopped.
func test_lab_idle_goes_at_once_when_a_project_starts() -> void:
	var state: GameState = SimClock.simulation.state
	state.clock.is_paused = true
	var lab: RoomState = PowerFixture.lab(state)
	lab.build_ticks_left = 0
	lab.powered_on = true
	StaffFixture.fill(state, lab)
	_shell.frame.alert_list.refresh()
	assert_bool(_has_kind(&"lab_idle")).is_true()
	var data: WireCardData = null
	for card: WireCardData in _wire().get_cards():
		data = card if card.kind == &"lab_idle" else data
	var start: WireAction = data.actions[0]
	assert_object(start.command).is_not_null()
	assert_str(start.help).contains("$")
	assert_str(WireLine.of(data, state)).starts_with("Research Lab · ")
	SimClock.simulation.submit(start.command)
	await _runner.await_input_processed()
	assert_bool(_has_kind(&"lab_idle")).is_false()


func test_a_returned_teams_card_names_its_world() -> void:
	var state: GameState = SimClock.simulation.state
	var entry: LogEntry = LogEntry.create(
		state.clock.tick, &"expedition", &"world_sill", {"reason": "returned"}
	)
	state.operations_log.entries.append(entry)
	assert_bool(DebriefRules.is_return_entry(entry)).is_true()
	var cards: Array[WireCardData] = WireRules.cards(state, []).filter(
		func(c: WireCardData) -> bool: return c.kind == &"team_returned"
	)
	assert_int(cards.size()).is_equal(1)
	assert_str(WireLine.of(cards[0], state)).is_equal(LocationName.of(&"world_sill", state))


## Act 1 playtest: the Drone was lost and nothing said it can be rebuilt.
func test_a_lost_drone_has_a_card_that_rebuilds_it() -> void:
	var state: GameState = ProbeFixture.state()
	assert_array(_drone_cards(state)).is_empty()
	state.probes.rack = 0
	var cards: Array[WireCardData] = _drone_cards(state)
	assert_int(cards.size()).is_equal(1)
	assert_str(WireLine.of(cards[0], state)).is_equal("Rebuild: $150k, 1 day")
	cards[0].actions[0].command.apply(state)
	assert_array(_drone_cards(state)).is_empty()


func _drone_cards(state: GameState) -> Array[WireCardData]:
	return WireRules.cards(state, []).filter(
		func(c: WireCardData) -> bool: return c.kind == &"drone_lost"
	)
