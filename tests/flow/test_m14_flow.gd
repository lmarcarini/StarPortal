## M14 The first hour end to end on the real content, from GameState.new_game (the M14-01 fresh
## start: nobody hired, the Power Plant off, no Capacitor Bank): the liaison's first call
## (conv_committee_briefing) leaves the opening checklist on the wire; the player switches the
## plant on, builds a Capacitor Bank and hires an analyst into the Control Room; the second call
## (conv_committee_excavation) hands over the excavation photo and sets excavation_call_made;
## the player dials SILL from the photo's glyphs and sends the scripted first trip, which cannot
## fail and copies the far log; the third call (conv_committee_reports) rings the moment it is
## home and hands out the field training, and the first report is paid. Field days use the
## real rules (the scripted trip never fails), so the flow does not depend on the dice. It
## drives commands and ticks, no UI.
## Bible: docs/content/location-record.md section 1
extends GdUnitTestSuite

const SILL: StringName = &"world_sill"
const BRIEFING: StringName = &"conv_committee_briefing"
const EXCAVATION: StringName = &"conv_committee_excavation"
const REPORTS: StringName = &"conv_committee_reports"
const PHOTO: StringName = &"doc_excavation_photo"
const MAX_TICKS: int = 30 * TimeMath.TICKS_PER_DAY

var _simulation: Simulation = null


func before_test() -> void:
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var state: GameState = GameState.new_game(7, defs.balance)
	var built: Result = GameSetup.build_new(state, defs)
	assert_bool(built.is_ok).override_failure_message(str(built.detail)).is_true()
	_simulation = built.value


func _state() -> GameState:
	return _simulation.state


func test_the_first_hour_flow() -> void:
	_fresh_start()
	_first_call_and_checklist()
	_second_call_and_the_photo()
	_dial_sill_and_send_the_scripted_trip()
	_third_call_and_the_first_report()


## Nobody on base, the plant off, no bank; no call has been heard and no flag is set.
func _fresh_start() -> void:
	var state: GameState = _state()
	assert_array(state.staff.people).is_empty()
	assert_bool(OpeningChecklist.is_issued(state)).is_false()
	assert_bool(OpeningChecklist.is_done(state, OpeningChecklist.PLANT)).is_false()
	assert_bool(state.flags.get(ScriptedTrip.CALLED_FLAG, false)).is_false()
	assert_bool(state.archive.has_document(PHOTO)).is_false()


func _first_call_and_checklist() -> void:
	_answer_call(BRIEFING)
	var state: GameState = _state()
	assert_bool(OpeningChecklist.is_open(state)).is_true()
	assert_bool(OpeningChecklist.is_done(state, OpeningChecklist.BANK)).is_false()
	assert_bool(OpeningChecklist.is_done(state, OpeningChecklist.STAFF)).is_false()
	_switch_plant_on()
	assert_bool(OpeningChecklist.is_done(state, OpeningChecklist.PLANT)).is_true()
	_build_bank()
	assert_bool(OpeningChecklist.is_done(state, OpeningChecklist.BANK)).is_true()
	assert_bool(OpeningChecklist.is_done(state, OpeningChecklist.STAFF)).is_false()
	_staff_control_room()
	assert_bool(OpeningChecklist.is_complete(state)).is_true()


func _second_call_and_the_photo() -> void:
	_answer_call(EXCAVATION)
	var state: GameState = _state()
	assert_bool(state.flags.get(ScriptedTrip.CALLED_FLAG, false)).is_true()
	assert_bool(state.archive.has_document(PHOTO)).is_true()
	assert_bool(ScriptedTrip.applies(state, SILL)).is_true()


func _dial_sill_and_send_the_scripted_trip() -> void:
	var state: GameState = _state()
	assert_array(ExpeditionRules.free_people(state)).is_empty()
	assert_bool(_submit(HireCommand.create(state.recruitment.candidates[0].id))).is_true()
	_until(func() -> bool: return not ExpeditionRules.free_people(state).is_empty())
	_dial(SILL)
	# The analyst stays in the Control Room (owner playtest 2026-12-17: room workers cannot go);
	# a second hire makes the first trip.
	var leader: PersonState = ExpeditionRules.free_people(state)[0]
	assert_bool(_submit(SendTeamCommand.create(TeamPick.create(leader.id, [])))).is_true()
	# The team walks to the Gate Room first and leaves when the last arrives (M16-07).
	_until(func() -> bool: return state.expedition.is_out())
	assert_bool(state.expedition.scripted).is_true()
	_until(
		func() -> bool:
			return state.gate.mode == GateState.RingMode.IDLE and not state.expedition.is_out()
	)
	assert_bool(state.flags.get(ScriptedTrip.DONE_FLAG, false)).is_true()
	assert_bool(state.worlds.is_log_copied(SILL)).is_true()


func _third_call_and_the_first_report() -> void:
	var state: GameState = _state()
	# The call rings the moment the team is home, whatever the cooldown (owner, 2026-12-21).
	var home: int = state.expeditions.trips[-1].ended_tick
	var ringing: int = ContactRules.next_pending(state, &"phone")
	assert_int(ringing).is_greater_equal(0)
	assert_int(state.factions.pending[ringing].since_tick - home).is_less_equal(1)
	_answer_call(REPORTS)
	for def: RequestDef in state.request_defs.values():
		if def.optional:
			assert_object(RequestRules.open_instance(state, def.id)).is_not_null()
	var before: int = state.budget.funds_k
	assert_bool(_submit(ReportWorldCommand.create(SILL))).is_true()
	assert_int(state.budget.funds_k).is_greater(before)
	assert_bool(_simulation.submit(ReportWorldCommand.create(SILL)).is_ok).is_false()


## The plant waits for the player (PlantHold.FLAG): it is still off here.
func _switch_plant_on() -> void:
	var plant: RoomState = _room(StartingBase.PLANT_DEF)
	assert_bool(plant.powered_on).is_false()
	assert_bool(_submit(SwitchRoomCommand.create(plant.id, true))).is_true()


## Places the Capacitor Bank above the spine and waits for the builders.
func _build_bank() -> void:
	var state: GameState = _state()
	var def_id: StringName = StartingBase.CAPACITOR_BANK_DEF
	var gate: RoomState = BaseSpots.gate_room(state.base)
	var target: Rect2i = BaseRules.footprint(gate, state.room_defs[gate.def_id])
	var spot: Vector2i = BaseSpots.nearest_spot(
		state.base, state.room_defs, def_id, gate.level, target
	)
	assert_bool(_submit(PlaceRoomCommand.create(def_id, gate.level, spot))).is_true()
	_until(func() -> bool: return OpeningChecklist.is_done(_state(), OpeningChecklist.BANK))


## Waits for an analyst on the candidate list, hires them and sends them to the Control Room.
func _staff_control_room() -> void:
	var state: GameState = _state()
	_until(func() -> bool: return _analyst_candidate() != null)
	assert_bool(_submit(HireCommand.create(_analyst_candidate().id))).is_true()
	var analyst: PersonState = state.staff.people[0]
	assert_str(String(analyst.role)).is_equal(String(StartingStaff.ANALYST))
	var control: RoomState = _room(OpeningChecklist.CONTROL_DEF)
	assert_bool(_submit(AssignStaffCommand.create(analyst.id, control.id))).is_true()


func _analyst_candidate() -> CandidateState:
	for candidate: CandidateState in _state().recruitment.candidates:
		if candidate.role == StartingStaff.ANALYST:
			return candidate
	return null


## Dials [param world] from the glyphs on the excavation photo once the Ring has the energy.
func _dial(world: StringName) -> void:
	var state: GameState = _state()
	var photo: DocumentDef = Registry.get_def(PHOTO) as DocumentDef
	var glyphs: Array[int] = []
	glyphs.assign(photo.answer_glyphs)
	var address: GateAddress = GateAddress.create(glyphs, state.galaxy.home().origin_glyph)
	var truth: GateAddress = state.galaxy.address_of(world, state.galaxy.home().origin_glyph)
	assert_array(address.coordinates).is_equal(truth.coordinates)
	_until(func() -> bool: return GateQueries.ticks_until_ready(state, address) == 0)
	assert_bool(_submit(DialCommand.create(address))).is_true()
	_until(func() -> bool: return state.gate.mode == GateState.RingMode.LOCKED)
	assert_str(String(state.gate.connected_world_id)).is_equal(String(world))


func _submit(command: Command) -> bool:
	var result: CommandResult = _simulation.submit(command)
	(
		assert_bool(result.is_ok)
		. override_failure_message("%s: %s" % [command.get_type(), result.error_code])
		. is_true()
	)
	return result.is_ok


func _room(def_id: StringName) -> RoomState:
	for room: RoomState in _state().base.rooms:
		if room.def_id == def_id:
			return room
	return null


## Runs until [param conversation] is waiting as a phone call, answers it and plays it out.
func _answer_call(conversation: StringName) -> void:
	_until(func() -> bool: return ContactRules.next_pending(_state(), &"phone") >= 0)
	var pending: PendingContact = _state().factions.pending[ContactRules.next_pending(
		_state(), &"phone"
	)]
	assert_str(String(pending.conversation)).is_equal(String(conversation))
	assert_bool(_simulation.submit(AnswerCallCommand.new()).is_ok).is_true()
	for guard: int in 40:
		var active: ActiveConversation = _state().conversations.active
		if active == null:
			return
		if active.phase == ActiveConversation.Phase.CHOICE:
			_simulation.submit(ChooseOptionCommand.new(0))
		else:
			_simulation.submit(AdvanceConversationCommand.new())
	assert_object(_state().conversations.active).is_null()


## Runs ticks until [param done] holds; fails past MAX_TICKS.
func _until(done: Callable) -> void:
	for tick: int in MAX_TICKS:
		if done.call():
			return
		_simulation.advance_tick()
	assert_bool(done.call()).override_failure_message("waited too long").is_true()
