## M13 Act 1 from SILL to HEARTH on the real content, driving commands and ticks (no UI), from a
## base that is already open (ClassicStart: the pre-M14 base and crew, so no first hour here):
## (1) the kit-free route SILL -> ... -> HEARTH, one Archaeological trip per world copying the
## far log whose out-links lead on; (2) the marks route: the seven mark documents collected, the
## notch order dialled from them locks HEARTH; (3) the caller route: the day 25 call files
## WAYSTATION, then FORD, MARKET and SHEAF, and meeting the Ushen at SHEAF ends Act 1 and, two
## hours after the report on them, brings the liaison's call; (4) the loadout: an Extreme
## condition without its kit turns the team back, with the kit it does not, and Beyond refuses;
## (5) a lore finding pays a report. These flow tests stand in for the old soak runs of the card.
## Field days use the real rules, so a trip that the dice hurt is sent again (a trip's log is
## copied however it ends).
## Bible: docs/content/act1-locations.md sections 3 to 5
extends GdUnitTestSuite

const FindCallReader := preload("res://tests/flow/find_call_reader.gd")
const PowerFixture := preload("res://tests/power/power_fixture.gd")
const SILL: StringName = &"world_sill"
const HEARTH: StringName = &"world_hearth"
const WAYSTATION: StringName = &"world_waystation"
const SHEAF: StringName = &"world_sheaf"
const CALLER_ROUTE: Array[StringName] = [
	&"world_waystation", &"world_ford", &"world_market", &"world_sheaf"
]
const MAX_TRIPS: int = 40
const MAX_TICKS: int = 12 * TimeMath.TICKS_PER_DAY

var _simulation: Simulation = null
var _defs: GameDefs = null


func before_test() -> void:
	TranslationServer.set_locale("en")
	_defs = GameDefs.from_registry(Registry)
	var balance: BalanceConfig = _defs.balance.duplicate()
	balance.capacitor_bank_capacity_mwh = 100000.0
	var state: GameState = ClassicStart.new_game(13, balance)
	PowerFixture.add_bank(state, 100)
	var built: Result = GameSetup.build(state, _defs)
	assert_bool(built.is_ok).override_failure_message(str(built.detail)).is_true()
	_simulation = built.value
	ExpeditionUnlock.unlock(_state())
	ClassicStart.add_operator(_state())
	_file_address(SILL)


func _state() -> GameState:
	return _simulation.state


func test_the_kit_free_route_from_sill_to_hearth() -> void:
	var route: Array[StringName] = _kit_free_route()
	assert_int(route.size()).is_equal(7)
	assert_str(String(route[0])).is_equal(String(SILL))
	assert_str(String(route[-1])).is_equal(String(HEARTH))
	for index: int in range(0, route.size() - 1):
		assert_bool(_state().address_book.find(_key_of(route[index + 1])) == null).is_true()
		_visit(route[index])
		assert_bool(_state().worlds.is_log_copied(route[index])).is_true()
		assert_bool(_state().address_book.find(_key_of(route[index + 1])) != null).is_true()


func test_the_marks_route_gives_hearths_address() -> void:
	var state: GameState = _state()
	var order: Array[int] = ContentCheckMarks.notch_order()
	assert_int(order.size()).is_equal(7)
	var rng := RandomNumberGenerator.new()
	for mark: Dictionary in ContentCheckMarks.MARKS:
		var world: StringName = mark["world"]
		var doc: StringName = mark["doc"]
		assert_bool(state.archive.has_document(doc)).is_false()
		PurposeReturns.archaeological(state, world, rng, [])
		assert_bool(state.archive.has_document(doc)).is_true()
	assert_int(ContentCheckMarks.MARKS.size()).is_equal(7)
	_dial_glyphs(order, HEARTH)


func test_the_caller_route_ends_act_1() -> void:
	var state: GameState = _state()
	state.clock.tick = 24 * TimeMath.TICKS_PER_DAY
	assert_bool(state.address_book.find(_key_of(WAYSTATION)) == null).is_true()
	assert_int(ContactRules.next_pending(state, &"phone")).is_equal(-1)
	_until(func() -> bool: return ContactRules.next_pending(_state(), &"phone") >= 0)
	assert_int(TimeMath.day_index(state.clock.tick)).is_equal(25)
	_answer_call(CallerRules.CONVERSATION)
	assert_bool(state.address_book.find(_key_of(WAYSTATION)) != null).is_true()
	for index: int in range(0, CALLER_ROUTE.size() - 1):
		_visit(CALLER_ROUTE[index])
		assert_bool(state.address_book.find(_key_of(CALLER_ROUTE[index + 1])) != null).is_true()
	assert_bool(Act1Rules.is_complete(state)).is_false()
	var committee: StringName = &"faction_committee"
	state.factions.met.append(committee)
	# This start skips the opening; its first call must not hold the Committee's line.
	state.conversations.count[OpeningChecklist.BRIEFING] = 1
	_contact(SHEAF)
	assert_bool(state.factions.met.has(Act1Rules.FIRST_PEOPLE)).is_true()
	assert_bool(Act1Rules.is_complete(state)).is_true()
	# Earth hears of them only from a report; the liaison rings two hours after it.
	var quiet: int = state.clock.tick + 5 * TimeMath.TICKS_PER_DAY
	_until(func() -> bool: return _state().clock.tick >= quiet)
	assert_bool(_liaison_pending()).is_false()
	assert_bool(_submit(ReportWorldCommand.create(SHEAF))).is_true()
	var reported: int = state.clock.tick
	_until(func() -> bool: return _liaison_pending())
	var wait: int = state.balance.people_call_minutes
	assert_int(state.clock.tick - reported).is_between(wait, wait + 1)
	_answer_call(Act1Rules.CONVERSATION)


func test_loadout_turns_back_and_refuses() -> void:
	var state: GameState = _state()
	var extreme: StringName = _world_where(false)
	var beyond: StringName = _world_where(true)
	assert_bool(extreme.is_empty() or beyond.is_empty()).is_false()
	_file_address(extreme)
	_visit(extreme)
	var page: TripPage = state.expeditions.trips[-1]
	assert_str(page.outcome).is_equal("early")
	assert_str(page.days[0]["outcome"]).is_equal(TripPages.TURNED_BACK)
	_file_address(beyond)
	_dial_world(beyond)
	var refused: CommandResult = _simulation.submit(SendTeamCommand.create(_analyst_pick([])))
	assert_str(String(refused.error_code)).is_equal(String(LoadoutRules.BEYOND_ANY_TEAM))
	_until(func() -> bool: return _state().gate.mode == GateState.RingMode.IDLE)
	_with_the_kit(extreme)


func test_a_lore_finding_pays_a_report() -> void:
	var state: GameState = _state()
	_visit(SILL)
	var found: Array[StringName] = state.worlds.lore.known_ids(SILL)
	assert_array(found).is_not_empty()
	var line_id: String = "lore:%s" % found[0]
	var lines: Array[ReportRules.Line] = ReportRules.due(state, SILL)
	var lore: Array[ReportRules.Line] = lines.filter(
		func(line: ReportRules.Line) -> bool: return line.finding.id == line_id
	)
	assert_int(lore.size()).is_equal(1)
	var before: int = state.budget.funds_k
	assert_bool(_simulation.submit(ReportWorldCommand.create(SILL)).is_ok).is_true()
	assert_int(state.budget.funds_k).is_greater(before + lore[0].amount_k - 1)
	assert_bool(state.worlds.reported.paid_of(SILL, line_id) != null).is_true()


## The loadout half that needs a kit: the same Extreme world with its kit is not turned back.
func _with_the_kit(world: StringName) -> void:
	var state: GameState = _state()
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world)
	var kits: Array[StringName] = []
	for condition: int in KitDef.Condition.size():
		var band: KitDef.Band = ConditionRules.band(facts, condition as KitDef.Condition)
		var kit: StringName = ConditionRules.kit_for(condition as KitDef.Condition, band)
		if band == KitDef.Band.EXTREME and not kit.is_empty() and not kits.has(kit):
			kits.append(kit)
	assert_bool(kits.is_empty()).is_false()
	state.research.kits.append_array(kits)
	assert_array(LoadoutRules.turned_back_by(facts, kits)).is_empty()
	_visit(world, kits)
	var page: TripPage = state.expeditions.trips[-1]
	assert_str(page.days[0]["outcome"]).is_not_equal(TripPages.TURNED_BACK)


## The shortest route from SILL to HEARTH along out-links that goes through no Extreme or Beyond
## world (a team with no kits would turn back or be refused there).
func _kit_free_route() -> Array[StringName]:
	var by_id: Dictionary[StringName, WorldDef] = {}
	for def: WorldDef in _defs.authored_worlds:
		by_id[def.id] = def
	var came_from: Dictionary[StringName, StringName] = {SILL: &""}
	var queue: Array[StringName] = [SILL]
	while not queue.is_empty():
		var current: StringName = queue.pop_front()
		for link: StringName in by_id[current].out_links:
			if by_id.has(link) and not came_from.has(link) and _is_kit_free(link):
				came_from[link] = current
				queue.append(link)
	var route: Array[StringName] = []
	var step: StringName = HEARTH
	while not step.is_empty() and came_from.has(step):
		route.push_front(step)
		step = came_from[step]
	return route


func _is_kit_free(world: StringName) -> bool:
	var facts: WorldFacts = WorldFactRules.facts_for_id(_state().galaxy, world)
	return (
		LoadoutRules.turned_back_by(facts, []).is_empty()
		and (LoadoutRules.beyond_error(_state(), world).is_empty())
	)


## An authored world whose conditions send a kit-less team home (Extreme, not Beyond) or, with
## [param beyond], refuse it.
func _world_where(beyond: bool) -> StringName:
	for def: WorldDef in _defs.authored_worlds:
		var facts: WorldFacts = WorldFactRules.facts_for_id(_state().galaxy, def.id)
		var worst: KitDef.Band = ConditionRules.worst_band(facts)
		if beyond and worst == KitDef.Band.BEYOND:
			return def.id
		if not beyond and worst == KitDef.Band.EXTREME:
			return def.id
	return &""


## The base's analyst who goes out (never the operator); a lost one (the dice are real) is
## replaced by a new hire.
func _analyst() -> PersonState:
	for person: PersonState in _state().staff.people:
		if person.role == StartingStaff.ANALYST and person.name != ClassicStart.OPERATOR:
			return person
	var analyst := PersonState.new()
	analyst.name = "Test Analyst"
	analyst.role = StartingStaff.ANALYST
	analyst.skill = 3
	_state().staff.add_person(analyst)
	return analyst


func _analyst_pick(kits: Array[StringName]) -> TeamPick:
	var pick: TeamPick = TeamPick.create(_analyst().id, [])
	pick.loadout = kits
	return pick


func _key_of(world: StringName) -> String:
	return _state().galaxy.address_of(world, _state().galaxy.home().origin_glyph).key()


func _file_address(world: StringName) -> void:
	var book: AddressBookState = _state().address_book
	if book.find(_key_of(world)) == null:
		book.entries.push_front(
			AddressEntry.create(_key_of(world), AddressEntry.Source.DOCUMENT, &"")
		)


## Dials [param world], sends the analyst on an Archaeological trip with [param kits] and waits
## until the team is home and the Ring is idle. A trip the dice hurt (the analyst injured or the
## far log not copied) is repeated after the analyst has been healed, up to MAX_TRIPS times: an
## analyst alone brings a log home about one time in five from the harder worlds.
func _visit(world: StringName, kits: Array[StringName] = []) -> void:
	for attempt: int in MAX_TRIPS:
		_dial_world(world)
		_heal()
		var pick: TeamPick = _analyst_pick(kits)
		# Room workers cannot go (owner playtest 2026-12-17): unassign them first.
		for person_id: StringName in pick.ids():
			_submit(UnassignStaffCommand.create(person_id))
		assert_bool(_submit(SendTeamCommand.create(pick))).is_true()
		_until(
			func() -> bool:
				return (
					_state().gate.mode == GateState.RingMode.IDLE
					and not _state().expedition.is_out()
				)
		)
		if _state().worlds.is_log_copied(world) or not kits.is_empty():
			return
		if _state().expeditions.trips[-1].outcome == "early":
			return
	assert_bool(_state().worlds.is_log_copied(world)).is_true()


func _heal() -> void:
	for person: PersonState in _state().staff.people:
		person.injury = PersonState.Injury.NONE
		person.recovery_left = 0


func _dial_world(world: StringName) -> void:
	var truth: GateAddress = _state().galaxy.address_of(world, _state().galaxy.home().origin_glyph)
	_dial_address(truth, world)


func _dial_glyphs(glyphs: Array[int], world: StringName) -> void:
	var coordinates: Array[int] = []
	coordinates.assign(glyphs)
	var address := GateAddress.create(coordinates, _state().galaxy.home().origin_glyph)
	_dial_address(address, world)


func _dial_address(address: GateAddress, world: StringName) -> void:
	var state: GameState = _state()
	_until(func() -> bool: return state.gate.mode == GateState.RingMode.IDLE)
	# The classic base has no Capacitor Bank to wait on (the M14 flow covers charging).
	state.power.stored_mwh = PowerRules.capacity_of(state, PowerRules.totals(state))
	assert_bool(_submit(DialCommand.create(address))).is_true()
	_until(func() -> bool: return state.gate.mode == GateState.RingMode.LOCKED)
	assert_str(String(state.gate.connected_world_id)).is_equal(String(world))


## Sends a medic (the Contact purpose) to [param world] and talks the first meeting through.
func _contact(world: StringName) -> void:
	var medic := PersonState.new()
	medic.name = "Test Medic"
	medic.role = StartingStaff.MEDIC
	medic.skill = 3
	_state().staff.add_person(medic)
	_dial_world(world)
	assert_bool(_submit(SendTeamCommand.create(TeamPick.create(medic.id, [])))).is_true()
	_until(func() -> bool: return _state().conversations.active != null)
	assert_bool(FirstMeeting.is_meeting(_state().conversations.active.conversation)).is_true()
	assert_bool(Act1Rules.is_complete(_state())).is_false()
	_talk()
	_until(
		func() -> bool:
			return (
				_state().gate.mode == GateState.RingMode.IDLE and not _state().expedition.is_out()
			)
	)


func _liaison_pending() -> bool:
	for contact: PendingContact in _state().factions.pending:
		if contact.conversation == Act1Rules.CONVERSATION:
			return true
	return false


func _submit(command: Command) -> bool:
	var result: CommandResult = _simulation.submit(command)
	(
		assert_bool(result.is_ok)
		. override_failure_message("%s: %s" % [command.get_type(), result.error_code])
		. is_true()
	)
	return result.is_ok


## Runs until [param conversation] is waiting as a phone call, answers it and plays it out.
func _answer_call(conversation: StringName) -> void:
	_until(func() -> bool: return ContactRules.next_pending(_state(), &"phone") >= 0)
	var pending: PendingContact = _state().factions.pending[ContactRules.next_pending(
		_state(), &"phone"
	)]
	assert_str(String(pending.conversation)).is_equal(String(conversation))
	assert_bool(_simulation.submit(AnswerCallCommand.new()).is_ok).is_true()
	_talk()


## Plays the open conversation out, taking the first answer allowed at each choice.
func _talk() -> void:
	for guard: int in 40:
		var active: ActiveConversation = _state().conversations.active
		if active == null:
			return
		if active.phase == ActiveConversation.Phase.CHOICE:
			for choice: Dictionary in ConversationRules.choices(_state()):
				if choice["enabled"]:
					var index: int = choice["index"]
					_simulation.submit(ChooseOptionCommand.new(index))
					break
		else:
			_simulation.submit(AdvanceConversationCommand.new())
	assert_object(_state().conversations.active).is_null()


## Runs ticks until [param done] holds; fails past MAX_TICKS.
func _until(done: Callable) -> void:
	for tick: int in MAX_TICKS:
		if done.call():
			return
		_simulation.advance_tick()
		FindCallReader.hear(_simulation)
	assert_bool(done.call()).override_failure_message("waited too long").is_true()
