## M10 Many teams end to end on the real content, from the "Gate station" scenario
## (docs/content/m10-many-teams.md): the mission sheet shows the team's stars as it is built (two
## soldiers: the leader's Military row lit at the best rank plus half a star). T-1 goes to SILL;
## with it out, LINTEL still takes T-2, and the rail offers SEND TEAM on a world with no team and
## HAIL TEAM on one with a team. T-1 comes home through the Ring while T-2 stays out; the card's
## strip shows both teams while both are out. T-2 then misses a check-in, calls, and is brought
## home with HAIL TEAM and Come through; the Log keeps its number. Field days pass without
## incident unless a step asks for a missed day, so the flow never depends on the dice.
## Bible: docs/content/m10-many-teams.md sections 1 to 4
extends GdUnitTestSuite

const SCENARIO: String = "res://data/scenarios/scenario_gate_station.json"
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")
const MAX_TICKS: int = 8 * TimeMath.TICKS_PER_DAY
const SILL: StringName = &"world_sill"
const LINTEL: StringName = &"world_lintel"

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null
var _was_on: bool = true
## The world whose team misses its next field day; &"" for none.
var _missing_world: StringName = &""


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


func _resolve_day(state: GameState, _index: int, _rng: RandomNumberGenerator) -> String:
	if state.expedition.world_id == _missing_world:
		return ExpeditionState.DAY_MISSED
	return ExpeditionState.DAY_OK


func test_many_teams_flow() -> void:
	_stars_then_t1_to_sill()
	_t2_to_lintel_with_t1_out()
	_t1_home_while_t2_stays()
	_t2_missing_and_brought_home()


## Two soldiers: the Hostile row is lit at the best rank (whole stars); nobody rolls the
## Environmental checks, a weak spot naming the engineer. GO sends T-1; CLOSE.
func _stars_then_t1_to_sill() -> void:
	_dial(SILL)
	_view.get_rail().press(&"team")
	var sheet: MissionSheet = _view.get_mission_sheet()
	sheet.pick(_id("Maj. Ruth Adair"))
	sheet.pick(_id("Sgt Owen Hale"))
	var rows: Array[TeamStars.Row] = sheet.get_stars().get_rows()
	var best: int = maxi(_person("Maj. Ruth Adair").skill, _person("Sgt Owen Hale").skill)
	var hostile: TeamStars.Row = rows[ThreatRules.Category.HOSTILE]
	assert_float(hostile.stars).is_equal(minf(5.0, best))
	assert_bool(hostile.is_purpose).is_true()
	assert_float(rows[ThreatRules.Category.ENVIRONMENTAL].stars).is_zero()
	assert_str("\n".join(sheet.get_weak_lines())).contains("engineer")
	sheet.go()
	assert_int(_state().expedition.number).is_equal(1)
	_view.get_console().press_main_key()
	_until(_idle_gate)


## With T-1 on SILL, LINTEL's rail offers SEND TEAM; T-2 goes; then LINTEL's key is HAIL TEAM.
func _t2_to_lintel_with_t1_out() -> void:
	_dial(LINTEL)
	assert_bool(SendRailRules.team_is_hail(_state())).is_false()
	_view.get_rail().press(&"team")
	var sheet: MissionSheet = _view.get_mission_sheet()
	assert_bool(sheet.visible).is_true()
	assert_bool(_id("Maj. Ruth Adair") in sheet.get_draft().people).is_false()
	sheet.pick(_id("Dr Tom Okafor"))
	assert_int(sheet.get_purpose()).is_equal(ExpeditionState.Purpose.SCIENTIFIC)
	sheet.go()
	# The team walks to the Gate Room first and leaves when the last arrives (M16-07).
	_until(func() -> bool: return _state().expeditions.teams().size() == 2)
	assert_array(_state().expeditions.teams()).has_size(2)
	assert_int(_state().expeditions.at_world(LINTEL).number).is_equal(2)
	_view.get_rail().refresh()
	assert_str(_view.get_rail().get_key(&"team").label).is_equal("STATION_RAIL_HAIL_TEAM")
	assert_object(TeamContactRules.talk_target(_state())).is_same(
		_state().expeditions.at_world(LINTEL)
	)
	_view.get_console().press_main_key()
	_until(_idle_gate)
	var card: TeamCard = _view.get_team_card()
	card._process(0.0)
	assert_array(card.get_strip().get_numbers()).is_equal([1, 2])


## T-1 (one day) comes home through the Ring; T-2 (two days) is still out.
func _t1_home_while_t2_stays() -> void:
	_until(func() -> bool: return not _state().expeditions.is_out_at(SILL))
	assert_bool(_state().expeditions.is_out_at(LINTEL)).is_true()
	_close_report()
	_until(_idle_gate)


## T-2 misses a check-in, calls from LINTEL; the call is ignored; LINTEL is dialled and HAIL
## TEAM brings it home with Come through.
func _t2_missing_and_brought_home() -> void:
	_missing_world = LINTEL
	var t2: ExpeditionState = _state().expeditions.at_world(LINTEL)
	_until(func() -> bool: return t2.mode == ExpeditionState.Mode.MISSING)
	_missing_world = &""
	_until(func() -> bool: return _state().gate.has_incoming())
	assert_int(_state().expeditions.caller_number).is_equal(2)
	_simulation.submit(IgnoreIncomingCommand.new())
	_dial(LINTEL)
	assert_str(_view.get_rail().get_key(&"team").label).is_equal("STATION_RAIL_HAIL_TEAM")
	_view.get_rail().press(&"team")
	_talk(0)
	_until(func() -> bool: return not _state().expeditions.any_out())
	_close_report()
	var lines: Array[LogEntry] = _state().operations_log.entries.filter(
		func(entry: LogEntry) -> bool: return entry.world_id == LINTEL
	)
	assert_str(ExpeditionLogText.call_sign(lines[-1].args)).starts_with("T-2")


func _person(person_name: String) -> PersonState:
	return _state().staff.find_person(_id(person_name))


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


func _close_report() -> void:
	var report: TeamReportScreen = _view.get_team_report()
	if report.visible:
		if report.get_name_slip().is_asking():
			report.get_name_slip().get_suggest_key().pressed.emit()
		report.get_close_key().activated.emit()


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
	assert_bool(done.call()).override_failure_message("waited too long").is_true()
