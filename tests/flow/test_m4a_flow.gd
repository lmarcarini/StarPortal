## The M4a loop through commands on the real content (M4-20): the Committee's call on day 2
## (the liaison's briefing; the addresses and the HEARTH survey are given by the test);
## dial HEARTH, hail it and answer the knocking (a hail does not meet the Ushen);
## accept and fulfil the survey and see the reward; an Ossar incoming wormhole answered and one
## ignored; the wormhole cannot be closed during a hail (M4.8-02); transcripts in the Archive.
## Bible: docs/content/m4-core-systems.md sections 2 to 4 and 8
extends GdUnitTestSuite

const DialFixture := preload("res://tests/gate/dial_fixture.gd")
const PowerFixture := preload("res://tests/power/power_fixture.gd")

var _state: GameState
var _simulation: Simulation


func before_test() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_state = ClassicStart.new_game(7, defs.balance)
	_simulation = GameSetup.build_new(_state, defs).value
	_state.clock.mode = ClockState.Mode.RUNNING


func _ticks(count: int) -> void:
	for index: int in count:
		_simulation.advance_tick()


func _submit(command: Command) -> void:
	var result: CommandResult = _simulation.submit(command)
	(
		assert_bool(result.is_ok)
		. override_failure_message("%s refused: %s" % [command.get_type(), result.error_code])
		. is_true()
	)
	_ticks(1)


## Continue through lines; at each choice take the first enabled answer; close at the end.
func _talk_to_the_end() -> void:
	for guard: int in 200:
		if _state.conversations.active == null:
			return
		if _state.conversations.active.phase != ActiveConversation.Phase.CHOICE:
			_submit(AdvanceConversationCommand.new())
			continue
		for choice: Dictionary in ConversationRules.choices(_state):
			if choice["enabled"]:
				var index: int = choice["index"]
				_submit(ChooseOptionCommand.new(index))
				break


## Builds the first Capacitor Bank and waits until it holds charge.
func _build_bank() -> void:
	_submit(PowerFixture.build_first_bank(_state))
	for guard: int in 30 * TimeMath.TICKS_PER_DAY:
		if PowerRules.capacity_of(_state, PowerRules.totals(_state)) > 0.0:
			return
		_ticks(1)


func _dial(world: StringName) -> void:
	_state.power.stored_mwh = PowerRules.capacity_of(_state, PowerRules.totals(_state))
	_submit(DialCommand.create(DialFixture.address_of(_state.galaxy, world)))
	_ticks(_state.balance.dial_duration_ticks + 1)
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.LOCKED)


func test_m4a_loop() -> void:
	_ticks(TimeMath.TICKS_PER_DAY + 1)
	assert_int(ContactRules.next_pending(_state, &"phone")).is_equal(0)
	var books: int = _state.address_book.entries.size()
	_submit(AnswerCallCommand.new())
	_talk_to_the_end()
	# The briefing no longer files addresses or offers a survey (M14-02): give both here.
	assert_int(_state.address_book.entries.size()).is_equal(books)
	for world: StringName in [&"world_hearth", &"world_tollgate"]:
		var file := AddAddressEffect.new()
		file.world = world
		StoryRules.apply(_state, file, &"test")
	var offer := OfferRequestEffect.new()
	offer.request = &"request_survey_hearth"
	StoryRules.apply(_state, offer, &"test")
	var survey: RequestRecord = RequestRules.open_instance(_state, &"request_survey_hearth")
	_submit(AcceptRequestCommand.new(survey.uid))
	assert_int(survey.state).is_equal(RequestRecord.RequestState.ACTIVE)
	_build_bank()
	_dial(&"world_hearth")
	_submit(HailCommand.new())
	assert_array(_state.factions.met).contains([Act1Rules.FIRST_PEOPLE])
	assert_bool(Act1Rules.is_complete(_state)).is_false()
	_talk_to_the_end()
	_ticks(1)
	assert_bool(Act1Rules.is_complete(_state)).is_true()
	assert_bool(_state.conversations.transcripts[-1].cut_off).is_false()
	var funds: int = _state.budget.funds_k
	WorldProgress.raise_status(_state, &"world_hearth", WorldsState.WorldStatus.SURVEYED)
	_ticks(1)
	assert_int(survey.state).is_equal(RequestRecord.RequestState.FULFILLED)
	assert_int(_state.budget.funds_k).is_equal(funds + 500)
	_submit(CloseWormholeCommand.new())
	# An Ossar incoming wormhole: answered, then another ignored.
	_submit(DebugStoryCommand.create(&"contact", &"conv_ossar_demand"))
	_ticks(1)
	assert_bool(_state.gate.has_incoming()).is_true()
	_submit(AnswerIncomingCommand.new())
	assert_str(String(_state.gate.connected_world_id)).is_equal("world_tollgate")
	_talk_to_the_end()
	_submit(CloseWormholeCommand.new())
	var step: int = FactionRules.attitude(_state, &"faction_ossar")
	_submit(DebugStoryCommand.create(&"contact", &"conv_ossar_demand"))
	_ticks(1)
	_submit(IgnoreIncomingCommand.new())
	assert_int(FactionRules.attitude(_state, &"faction_ossar")).is_equal(step)
	# The wormhole cannot be closed while a hail runs over it (M4.8-02).
	_dial(&"world_tollgate")
	_submit(HailCommand.new())
	var refused: CommandResult = _simulation.submit(CloseWormholeCommand.new())
	assert_str(String(refused.error_code)).is_equal("conversation_running")
	_talk_to_the_end()
	for record: TranscriptRecord in _state.conversations.transcripts:
		assert_bool(_state.archive.has_document(TranscriptText.archive_id(record.uid))).is_true()
	assert_int(_state.conversations.transcripts.size()).is_greater_equal(4)
	var data: Dictionary = JSON.parse_string(JSON.stringify(_state.to_dict()))
	assert_array(GameState.validate_dict(data)).is_empty()
