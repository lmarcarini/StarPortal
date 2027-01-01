## M3a end to end, headless, in the running shell over the real data/ content
## (docs/content/m3-beyond-the-ring.md section 1, "The loop in one page"): a new game; the bank
## is built from the Gate Room's button and SILL is dialed. On the open wormhole the send
## rail's DRONE key sends the Drone (M11-04), whose flight screen shows until it lands: SILL is
## Probed and Expeditions unlock. The World Report (Archive, Worlds)
## shows the threat and its Plan expedition opens the mission sheet on the Gate station,
## prefilled for a Survey of SILL; GO sends T-1 through the same lock. The team comes home
## with SILL Visited (M12-02: only a soldier-led Survey makes it Surveyed), ending the Prologue
## (once). A second Survey, whose first check-in is
## forced missed, pauses the game and opens the rescue alert; Go to Gate, a new lock and TEAM
## (signal T-1) bring the team home and close the window.
## Bible: docs/content/m3-beyond-the-ring.md sections 1, 2, 4 and 7,
## technical-architecture.md#testing-and-tooling
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const M15Player := preload("res://tests/gate/m15_player.gd")
const UiInput := preload("res://tests/ui/fixtures/ui_input.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

## Seed of the played game, as in test_m27_flow.gd.
const SEED: int = 20_261_105
const SILL: StringName = &"world_sill"
## Most ticks the test waits for anything.
const MAX_WAIT_TICKS: int = 10 * TimeMath.TICKS_PER_DAY

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null
var _real_saves_dir: String = ""
var _real_locale: String = ""
var _messages: Array[String] = []


func before_test() -> void:
	_real_saves_dir = SaveService.saves_dir
	_real_locale = TranslationServer.get_locale()
	SaveService.saves_dir = "user://test_m3a_flow_%d" % Time.get_ticks_usec()
	TranslationServer.set_locale("en")
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = SEED
	ClassicStart.use_in_shell()
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()
	_messages.clear()


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()
	SaveService.saves_dir = _real_saves_dir
	TranslationServer.set_locale(_real_locale)


func test_first_threshold_team_and_a_rescue() -> void:
	var player: M15Player = M15Player.new(SimClock.simulation)
	assert_bool(player.state().clock.is_paused).is_true()
	await _build_bank_from_gate_room(player)
	await _lock_sill(player)
	await _probe_with_the_drone(player)
	await _plan_from_the_world_report()
	await _send_and_close(player)
	await _check_in_and_come_home(player)
	_force_a_missed_check_in(player)
	await _lock_sill(player)
	await _plan_from_the_world_report()
	await _send_and_close(player)
	await _miss_and_open_the_alert(player)
	await _rescue(player)
	assert_array(player.rejections).is_empty()


## Asking for a bank places the bank's ghost; one confirm builds it.
func _build_bank_from_gate_room(player: M15Player) -> void:
	await _key(KEY_F1)
	# The Gate's BUILD BANK key is gone (2026-12-09): the request it made, straight.
	ViewRequests.capacitor_bank(_shell.view_switcher)
	await UiInput.settle(_shell.view_switcher)
	var base := _shell.view_switcher.get_view(&"base") as BaseView
	base.get_build().get_ghost().confirm()
	_wait(player, func() -> bool: return not player.state().power.charge_rates.is_empty())


## Charges for SILL, dials it and, in the Gate Room, clicks the open Ring for the portal view
## and its keys (the station itself shows no send keys, owner 2026-12-20).
func _lock_sill(player: M15Player) -> void:
	var sill: GateAddress = player.address(M15Player.PUZZLES[0]["glyphs"])
	assert_bool(player.wait_for_charge(sill)).is_true()
	assert_int(player.dial(sill).outcome).is_equal(DialOutcome.Kind.LOCK)
	await _key(KEY_F1)
	await _runner.await_input_processed()
	_station().get_rail().refresh()
	assert_bool(_station().get_rail().visible).is_false()
	await UiInput.click(_station().find_child("PortalHotspot", true, false) as Control)
	assert_bool(_station().portal.visible).is_true()
	# The keys wait while people walk the ramp.
	for second: int in 300:
		if not _station().portal.is_busy():
			break
		_station().get_floor().advance(1.0)
	assert_bool(_station().portal.is_busy()).is_false()
	await _runner.simulate_frames(2)
	_rail().refresh()
	assert_bool(_rail().visible).is_true()


## DRONE flies at once: the Drone is seen flying into the Ring, then the feed opens; Return cuts
## it short, the summary waits and Back dismisses it. SILL is Probed and Expeditions unlock.
func _probe_with_the_drone(player: M15Player) -> void:
	await UiInput.click(_rail().get_key(&"drone"))
	if not player.state().clock.is_paused:
		_steps(player, 1)
	var screen: DroneScreen = _station().get_drone_screen()
	assert_int(screen.get_phase()).is_equal(DroneScreen.Phase.LAUNCH)
	screen.get_launch().advance(DroneLaunch.SECONDS)
	assert_int(screen.get_phase()).is_equal(DroneScreen.Phase.FEED)
	await UiInput.click(screen.get_return_button())
	assert_int(screen.get_phase()).is_equal(DroneScreen.Phase.SUMMARY)
	assert_bool(screen.get_back_button().disabled).is_true()
	await UiInput.click(screen.get_name_slip().get_suggest_key())
	await UiInput.click(screen.get_back_button())
	assert_bool(screen.is_open()).is_false()
	await UiInput.click(_station().portal.get_leave_key())
	assert_bool(_station().portal.visible).is_false()
	assert_bool(player.state().worlds.has_reached(SILL, WorldsState.WorldStatus.PROBED)).is_true()
	assert_bool(player.state().probes.has_photo(SILL, "wide")).is_true()
	assert_bool(ExpeditionUnlock.is_unlocked(player.state())).is_true()


## Office, SILL's folder (the Archive's Worlds tab went in M19-03): the record shows the
## Drone's atmosphere; Plan expedition opens the Gate's mission sheet on SILL, empty (M9); a
## scientist and three others are picked for a Scientific trip.
func _plan_from_the_world_report() -> void:
	_shell.view_switcher.show_view(ViewSwitcher.OFFICE)
	await UiInput.settle(_shell)
	var office := _shell.view_switcher.get_view(ViewSwitcher.OFFICE) as OfficeView
	office.open_record(SILL)
	var report: LocationRecordPanel = office.location_desk.get_record()
	assert_str(report.get_value_of("Atmosphere")).is_not_equal(RecordValues.UNKNOWN_TEXT)
	await UiInput.settle(_shell)
	await UiInput.click(report.get_plan_button())
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("gate_room")
	var sheet: MissionSheet = _station().get_mission_sheet()
	assert_bool(sheet.visible).is_true()
	assert_str(String(sheet.get_draft().world_id)).is_equal(String(SILL))
	assert_array(sheet.get_draft().people).is_empty()
	var state: GameState = SimClock.simulation.state
	for person: PersonState in _pick_team(state):
		sheet.pick(person.id)
	assert_int(sheet.get_draft().purpose(state)).is_equal(ExpeditionState.Purpose.SCIENTIFIC)
	assert_str(String(sheet.reason())).is_empty()


## A scientist to lead, then up to three other free people.
func _pick_team(state: GameState) -> Array[PersonState]:
	var free: Array[PersonState] = ExpeditionRules.free_people(state)
	var team: Array[PersonState] = []
	for person: PersonState in free:
		if person.role == StartingStaff.SCIENTIST:
			team.append(person)
			break
	for person: PersonState in free:
		if team.size() < 4 and not team.has(person):
			team.append(person)
	return team


## GO on the mission sheet sends T-1 through the open wormhole, which then closes.
func _send_and_close(player: M15Player) -> void:
	_station().get_mission_sheet().go()
	await _runner.await_input_processed()
	# The team walks to the Gate Room first and leaves when the last one arrives (M16-07).
	_wait(
		player, func() -> bool: return player.state().expedition.mode != ExpeditionState.Mode.IDLE
	)
	assert_int(player.state().expedition.mode).is_equal(ExpeditionState.Mode.AWAY)
	assert_bool(player.close_wormhole()).is_true()


## The Survey works silently (a team talks only through an open gate, M4.9-11) and comes home
## at +48 h: SILL is Visited, the plan clears and the team report opens on the Gate; CLOSE.
func _check_in_and_come_home(player: M15Player) -> void:
	var state: GameState = player.state()
	_wait(player, func() -> bool: return state.gate.has_incoming())
	_see_the_call()
	assert_int(state.expedition.mode).is_equal(ExpeditionState.Mode.IDLE)
	_wait(player, func() -> bool: return state.gate.mode == GateState.RingMode.IDLE)
	assert_bool(state.worlds.has_reached(SILL, WorldsState.WorldStatus.VISITED)).is_true()
	var prologue: String = "Prologue complete: the first Threshold team is home."
	assert_str(_shell.get_toast_text()).is_equal(prologue)
	assert_bool(state.flags.get(ExpeditionSystem.PROLOGUE_FLAG, false)).is_true()
	var lines: Array = state.operations_log.entries.filter(
		func(e: LogEntry) -> bool: return e.args.get("reason", "") == "prologue"
	)
	assert_int(lines.size()).is_equal(1)
	await _runner.await_input_processed()
	var report: TeamReportScreen = _station().get_team_report()
	assert_bool(report.visible).is_true()
	assert_int(report.get_debrief().outcome).is_equal(DebriefRules.Outcome.SUCCESS)
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("gate_room")
	# The Drone's flight already asked for the name.
	assert_bool(report.get_name_slip().is_asking()).is_false()
	await UiInput.click(report.get_close_key())
	assert_bool(report.visible).is_false()
	await _runner.simulate_frames(20)
	assert_bool(_station().portal.visible).is_false()


## The team's call plays in the portal view until it is down the ramp and its report is up.
func _see_the_call() -> void:
	var watch: IncomingWatch = _station().find_child("IncomingWatch", true, false)
	assert_int(watch.get_stage()).is_equal(IncomingWatch.Stage.LOCKING)
	for step: int in 600:
		if not watch.is_playing():
			break
		watch.advance(0.1)
	assert_int(watch.get_stage()).is_equal(IncomingWatch.Stage.REPORT)


## The game's own ExpeditionSystem misses the next team's first check-in (field events' worst
## setback, forced here so the run does not depend on a roll).
func _force_a_missed_check_in(player: M15Player) -> void:
	for system: SimSystem in player.simulation._systems:
		if system is ExpeditionSystem:
			(system as ExpeditionSystem).resolve_day = (func(
				_s: GameState, day: int, _r: RandomNumberGenerator
			) -> String:
				return ExpeditionState.DAY_MISSED if day == 0 else ExpeditionState.DAY_OK)


## At the missed check-in the game pauses and the rescue alert opens over the tab.
func _miss_and_open_the_alert(player: M15Player) -> void:
	var state: GameState = player.state()
	_wait(player, func() -> bool: return state.expedition.mode == ExpeditionState.Mode.MISSING)
	await _runner.await_input_processed()
	var alert: RescueAlert = _shell.get_rescue_alert()
	assert_bool(alert.visible).is_true()
	assert_bool(state.clock.is_paused).is_true()
	var call_sign: String = TeamCardText.call_sign(state.expedition.number)
	assert_str(alert.texts()[0]).starts_with(call_sign + " MISSED ITS CHECK-IN (")
	assert_bool(_shell.get_alert_stack().get_rescue_button().visible).is_true()
	await UiInput.click(alert.get_gate_button())
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("gate_room")
	_wait(player, func() -> bool: return state.gate.has_incoming())
	_see_the_call()
	await _runner.await_input_processed()
	assert_bool(_shell.get_dialogue_screen().visible).is_true()
	for guard: int in 20:
		var active: ActiveConversation = state.conversations.active
		if active == null:
			break
		if active.phase == ActiveConversation.Phase.CHOICE:
			player.simulation.submit(ChooseOptionCommand.new(1))
		else:
			player.simulation.submit(AdvanceConversationCommand.new())
	assert_int(state.gate.mode).is_equal(GateState.RingMode.IDLE)
	await _runner.simulate_frames(20)
	assert_bool(_station().portal.visible).is_false()


## A new lock on SILL, HAIL TEAM and Come through (M9-06, which replaced Signal T-1): the team
## reaches the Ring 15 minutes later; the window closes, the alert and its stack entry hide, and
## no one is left away.
func _rescue(player: M15Player) -> void:
	var state: GameState = player.state()
	await _lock_sill(player)
	var hail_key: IconKey = _rail().get_key(&"team")
	assert_bool(hail_key.visible).is_true()
	assert_str(hail_key.label).is_equal("STATION_RAIL_HAIL_TEAM")
	await UiInput.click(hail_key)
	var active: ActiveConversation = state.conversations.active
	assert_str(String(active.conversation)).is_equal(String(TeamContactRules.CALL_CONVERSATION))
	for guard: int in 20:
		if state.conversations.active == null:
			break
		if state.conversations.active.phase == ActiveConversation.Phase.CHOICE:
			player.simulation.submit(ChooseOptionCommand.new(0))
		else:
			player.simulation.submit(AdvanceConversationCommand.new())
	assert_int(state.expedition.signal_tick).is_greater_equal(0)
	_wait(player, func() -> bool: return state.expedition.mode == ExpeditionState.Mode.IDLE)
	await _runner.await_input_processed()
	assert_bool(_shell.get_rescue_alert().visible).is_false()
	assert_bool(_shell.get_alert_stack().get_rescue_button().visible).is_false()
	assert_bool(player.close_wormhole()).is_true()
	var prologues: Array = state.operations_log.entries.filter(
		func(e: LogEntry) -> bool: return e.args.get("reason", "") == "prologue"
	)
	assert_int(prologues.size()).is_equal(1)


func _station() -> GateStationView:
	return _shell.view_switcher.get_view(&"gate_room") as GateStationView


## The portal view's keys.
func _rail() -> SendRail:
	return _station().portal.get_rail()


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await _runner.await_input_processed()


func _steps(player: M15Player, ticks: int) -> void:
	for index: int in ticks:
		player.step()


## Runs the clock until [param done] holds; returns the ticks it took (fails past the limit).
func _wait(player: M15Player, done: Callable) -> int:
	var ticks: int = 0
	while not done.call():
		assert_int(ticks).is_less(MAX_WAIT_TICKS)
		if ticks >= MAX_WAIT_TICKS:
			return ticks
		player.step()
		ticks += 1
	return ticks
