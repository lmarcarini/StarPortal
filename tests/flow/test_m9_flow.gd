## M9 Expeditions first end to end on the real content, from the "Gate station" scenario
## (docs/content/m9-expeditions-first.md): the mission sheet opens empty and the leader sets the
## purpose. A one-person Survey to SILL confirms its threat; an Archaeological trip copies SILL's
## far log; a Scientific trip visits LINTEL; at STILLWATER a Survey with an analyst marks the anchor
## recoverable (M12-02: the analyst finds retrievables), a Salvage brings it home and a Contact
## mission meets its people. A team that goes missing is brought home with HAIL TEAM and Come
## through. A mission order sends its picked team, and fails when one of them is injured before the
## send. Field days pass without incident unless a step asks for a missed day, so the flow never
## depends on the dice.
## Bible: docs/content/m9-expeditions-first.md sections 2 to 8
extends GdUnitTestSuite

const SCENARIO: String = "res://data/scenarios/scenario_gate_station.json"
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")
const FindCallReader := preload("res://tests/flow/find_call_reader.gd")
const M15Player := preload("res://tests/gate/m15_player.gd")
const MAX_TICKS: int = 8 * TimeMath.TICKS_PER_DAY
const SILL: StringName = &"world_sill"
const LINTEL: StringName = &"world_lintel"
const STILLWATER: StringName = &"world_stillwater"
const ANCHOR: StringName = &"iron_object"
## A faction the scenario knows, set as STILLWATER's controller for the Contact step.
const PEOPLE: StringName = &"faction_kindred"

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null
var _was_on: bool = true
## The result every field day gets (ExpeditionState.DAY_RESULTS).
var _day: String = ExpeditionState.DAY_OK


func before_test() -> void:
	TranslationServer.set_locale("en")
	_was_on = Settings.get_bool(&"gameplay", &"auto_open_team_report")
	Settings.set_value(&"gameplay", &"auto_open_team_report", true)
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var loaded: Result = SaveService.load_file(SCENARIO, defs)
	assert_bool(loaded.is_ok).override_failure_message(str(loaded.detail)).is_true()
	var state: GameState = loaded.value
	state.flags[ResearchPerks.RING_RADIO] = true
	_simulation = GameSetup.build(state, defs).value
	ClassicStart.add_operator(_simulation.state)
	for system: SimSystem in _simulation._systems:
		if system is ExpeditionSystem:
			(system as ExpeditionSystem).resolve_day = _resolve_day
	SimClock.start(_simulation)
	EventBus.bind_simulation(_simulation)
	_holder = Control.new()
	_holder.size = Vector2(1920, 1080)
	_holder.theme = UiThemeBuilder.build(1.0)
	add_child(_holder)
	_view = VIEW.instantiate() as GateStationView
	_holder.add_child(_view)
	_view.setup(_simulation)


func after_test() -> void:
	Settings.set_value(&"gameplay", &"auto_open_team_report", _was_on)
	EventBus.bind_simulation(null)
	SimClock.stop()
	_holder.free()


func _resolve_day(_state_now: GameState, _index: int, _rng: RandomNumberGenerator) -> String:
	return _day


func test_expeditions_first_flow() -> void:
	_military_to_sill()
	_archaeology_at_sill()
	_survey_lintel()
	_salvage_the_anchor()
	_contact_at_stillwater()
	_rescue_a_missing_team()
	_mission_orders()


## The sheet opens empty with NO LEADER; one soldier makes a Military trip, never blind; it
## comes home with SILL's threat known.
func _military_to_sill() -> void:
	_dial(SILL)
	_view.get_rail().press(&"team")
	var sheet: MissionSheet = _view.get_mission_sheet()
	assert_bool(sheet.visible).is_true()
	assert_array(sheet.get_draft().people).is_empty()
	assert_int(sheet.get_purpose()).is_equal(ExpeditionState.Purpose.NONE)
	assert_str(String(sheet.reason())).is_equal("no_leader")
	sheet.pick(_id("Maj. Ruth Adair"))
	assert_int(sheet.get_purpose()).is_equal(ExpeditionState.Purpose.SURVEY)
	sheet.go()
	var trip: ExpeditionState = _state().expedition
	assert_int(trip.purpose).is_equal(ExpeditionState.Purpose.SURVEY)
	assert_array(trip.member_ids()).has_size(1)
	_close_and_wait_home()
	var report: WorldReport = _state().worlds.report_of(SILL)
	assert_int(report.confidence_of(WorldReport.Fact.THREAT)).is_equal(WorldReport.Confidence.GOOD)


## An analyst leads: the far Ring's log of SILL comes home in the Address Book.
func _archaeology_at_sill() -> void:
	var listed: Array[String] = ConsoleLog.listed_keys(_state(), SILL)
	_send(SILL, ["Mira Kovacs", "Dr Ana Ferreira"], ExpeditionState.Purpose.ARCHAEOLOGICAL)
	_close_and_wait_home()
	assert_bool(_state().worlds.is_log_copied(SILL)).is_true()
	for key: String in listed:
		assert_object(_state().address_book.find(key)).is_not_null()


## A scientist leads to LINTEL: visited, its star system confirmed, a survey report filed.
func _survey_lintel() -> void:
	_send(LINTEL, ["Dr Tom Okafor", "Sgt Owen Hale"], ExpeditionState.Purpose.SCIENTIFIC)
	_close_and_wait_home()
	var visited: WorldsState.WorldStatus = WorldsState.WorldStatus.VISITED
	assert_bool(_state().worlds.has_reached(LINTEL, visited)).is_true()
	var report: WorldReport = _state().worlds.report_of(LINTEL)
	var star: WorldReport.Fact = WorldReport.Fact.STAR_SYSTEM
	assert_int(report.confidence_of(star)).is_equal(WorldReport.Confidence.GOOD)


## A Survey with an analyst marks STILLWATER's anchor recoverable; an engineer's Salvage brings
## it home.
func _salvage_the_anchor() -> void:
	_send(STILLWATER, ["Maj. Ruth Adair", "Mira Kovacs"], ExpeditionState.Purpose.SURVEY)
	_close_and_wait_home()
	assert_bool(_state().worlds.targets.is_recoverable(STILLWATER, ANCHOR)).is_true()
	_send(
		STILLWATER, ["Sgt Lena Brandt", "Cpl Raul Mendes"], ExpeditionState.Purpose.SALVAGE, ANCHOR
	)
	assert_str(String(_state().expedition.target_id)).is_equal(String(ANCHOR))
	_close_and_wait_home()
	assert_bool(_state().flags.get(ExpeditionReturns.ANCHOR_FLAG, false)).is_true()


## A medic leads a Contact mission to STILLWATER's people: they are met.
func _contact_at_stillwater() -> void:
	_state().galaxy.get_world(STILLWATER).controller = PEOPLE
	var medic := PersonState.new()
	medic.name = "Dr Iris Vale"
	medic.role = StartingStaff.MEDIC
	medic.skill = 3
	_state().staff.add_person(medic)
	_send(STILLWATER, ["Dr Iris Vale"], ExpeditionState.Purpose.CONTACT)
	_close_and_wait_home()
	assert_bool(_state().factions.met.has(PEOPLE)).is_true()


## The team misses its first day and calls; the call is let ring out. The base dials SILL:
## TEAM reads HAIL TEAM and opens the distress conversation; Come through brings it home.
func _rescue_a_missing_team() -> void:
	_send(SILL, ["Dr Ana Ferreira"], ExpeditionState.Purpose.SCIENTIFIC)
	_day = ExpeditionState.DAY_MISSED
	_view.get_console().press_main_key()
	_until(func() -> bool: return _state().expedition.mode == ExpeditionState.Mode.MISSING)
	_day = ExpeditionState.DAY_OK
	_until(func() -> bool: return _state().gate.has_incoming())
	_simulation.submit(IgnoreIncomingCommand.new())
	_dial(SILL)
	var key: IconKey = _view.get_rail().get_key(&"team")
	assert_str(key.label).is_equal("STATION_RAIL_HAIL_TEAM")
	_view.get_rail().press(&"team")
	var active: ActiveConversation = _state().conversations.active
	assert_str(String(active.conversation)).is_equal(String(TeamContactRules.CALL_CONVERSATION))
	_talk(0)
	assert_int(_state().expedition.signal_tick).is_greater_equal(0)
	_until(func() -> bool: return _state().expedition.mode == ExpeditionState.Mode.IDLE)
	_close_report()
	_until(_idle_gate)


## From a closed gate: an order sends its picked team; an order whose member is injured before
## the send fails, and the gate closes (owner, 2026-11-28: no dropping or promotion).
func _mission_orders() -> void:
	_order(SILL, ["Sgt Owen Hale"])
	_until(func() -> bool: return _state().expedition.mode == ExpeditionState.Mode.AWAY)
	assert_int(_state().expedition.purpose).is_equal(ExpeditionState.Purpose.SURVEY)
	_until(_idle_gate)
	_until(func() -> bool: return _state().expedition.mode == ExpeditionState.Mode.IDLE)
	_close_report()
	_until(_idle_gate)
	_order(SILL, ["Dr Tom Okafor", "Mira Kovacs"])
	var mira: PersonState = _state().staff.find_person(_id("Mira Kovacs"))
	InjuryRules.injure(mira, PersonState.Injury.LIGHT)
	_until(func() -> bool: return not _state().expeditions.order.is_active())
	assert_int(_state().expeditions.order.phase).is_equal(MissionOrder.Phase.FAILED)
	assert_int(_state().expedition.mode).is_equal(ExpeditionState.Mode.IDLE)
	_until(_idle_gate)


func _state() -> GameState:
	return _simulation.state


func _id(person_name: String) -> StringName:
	for person: PersonState in _state().staff.people:
		if person.name == person_name:
			return person.id
	return &""


## Charges, dials [param world] (its card when it has one, else its true address) and runs to
## the lock; the rail is refreshed.
func _dial(world: StringName) -> void:
	_until(_idle_gate)
	var address: GateAddress = _state().galaxy.address_of(
		world, _state().galaxy.home().origin_glyph
	)
	_until(func() -> bool: return GateQueries.ticks_until_ready(_state(), address) == 0)
	assert_bool(_simulation.submit(DialCommand.create(address)).is_ok).is_true()
	_until(func() -> bool: return _state().gate.mode == GateState.RingMode.LOCKED)
	assert_str(String(_state().gate.connected_world_id)).is_equal(String(world))
	_view.get_rail().refresh()


## Dials [param world], presses TEAM, picks [param names] (the first leads), checks the stamp
## shows [param purpose], chooses [param target] and presses GO.
func _send(world: StringName, names: Array, purpose: int, target: StringName = &"") -> void:
	_dial(world)
	_view.get_rail().press(&"team")
	var sheet: MissionSheet = _view.get_mission_sheet()
	assert_bool(sheet.visible).is_true()
	for person_name: Variant in names:
		# Room workers cannot go (owner playtest 2026-12-17): unassign them first.
		_simulation.submit(UnassignStaffCommand.create(_id(str(person_name))))
		sheet.pick(_id(str(person_name)))
	assert_int(sheet.get_purpose()).is_equal(purpose)
	if not target.is_empty():
		sheet.choose_target(target)
	assert_str(String(sheet.reason())).is_empty()
	sheet.go()
	# The team walks to the Gate Room first and leaves when the last arrives (M16-07).
	_until(func() -> bool: return _state().expedition.is_out())
	assert_int(_state().expedition.mode).is_equal(ExpeditionState.Mode.AWAY)
	assert_int(_state().expedition.purpose).is_equal(purpose)


## CLOSE, then runs until the team is home; the team report opens and is closed.
func _close_and_wait_home() -> void:
	_view.get_console().press_main_key()
	_until(func() -> bool: return _state().expedition.mode == ExpeditionState.Mode.IDLE)
	_close_report()
	_until(_idle_gate)


func _close_report() -> void:
	var report: TeamReportScreen = _view.get_team_report()
	if report.visible:
		if report.get_name_slip().is_asking():
			report.get_name_slip().get_suggest_key().pressed.emit()
		report.get_close_key().activated.emit()


## Orders a mission to [param world] from its card with [param names].
func _order(world: StringName, names: Array) -> void:
	_until(_idle_gate)
	var address: GateAddress = _state().galaxy.address_of(
		world, _state().galaxy.home().origin_glyph
	)
	_view.get_rack().rebuild()
	var destination: GateDestination = GateDestination.of(address, "", world)
	for card: DestinationCard in _view.get_rack().get_cards():
		if card.get_destination().world_id == world:
			destination = card.get_destination()
	_view.get_rack().order_requested.emit(destination)
	var sheet: MissionSheet = _view.get_mission_sheet()
	assert_bool(sheet.is_order()).is_true()
	for person_name: Variant in names:
		# Room workers cannot go (owner playtest 2026-12-17): unassign them first.
		_simulation.submit(UnassignStaffCommand.create(_id(str(person_name))))
		sheet.pick(_id(str(person_name)))
	_until(func() -> bool: return sheet.reason() == &"")
	sheet.go()
	assert_bool(_state().expeditions.order.is_active()).is_true()


func _talk(answer: int) -> void:
	for guard: int in 20:
		var active: ActiveConversation = _state().conversations.active
		if active == null:
			return
		if active.phase == ActiveConversation.Phase.CHOICE:
			_simulation.submit(ChooseOptionCommand.new(answer))
		else:
			_simulation.submit(AdvanceConversationCommand.new())


func _idle_gate() -> bool:
	return _state().gate.mode == GateState.RingMode.IDLE and not _state().gate.has_incoming()


## Runs ticks until [param done] holds; fails past MAX_TICKS.
func _until(done: Callable) -> void:
	for tick: int in MAX_TICKS:
		if done.call():
			return
		_simulation.advance_tick()
		FindCallReader.hear(_simulation)
	assert_bool(done.call()).override_failure_message("waited too long").is_true()
