## The M4.10 frame end to end on the real content, from the "Gate station" scenario in the
## full shell: from the Base, a candidate on the wire and REVIEW; a lab idle card starts a
## project; the phone call card ANSWERs and the liaison's briefing is read;
## the gate monitor lights during a dial from another station; the station keys reach every
## old screen.
## Bible: docs/content/interface-rethink.md sections 3, 5 and 6
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"
const SCENARIO: String = "res://data/scenarios/scenario_gate_station.json"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null


func before_test() -> void:
	TranslationServer.set_locale("en")
	var loaded: Result = SaveService.load_file(SCENARIO, GameDefs.from_registry(Registry))
	assert_bool(loaded.is_ok).override_failure_message(str(loaded.detail)).is_true()
	var state: GameState = loaded.value
	GameStart.start_scenario(&"gate_station", state)
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_runner = scene_runner(_shell)
	await _runner.simulate_frames(3)


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()
	GameStart.reset()


func _sim() -> Simulation:
	return SimClock.simulation


func _wire() -> Wire:
	return _shell.frame.wire


## Presses key [param key_id] on the wire card of [param kind].
func _press(kind: StringName, key_id: StringName) -> void:
	_wire().refresh()
	var card: WireCard = _wire().card_of(kind)
	assert_object(card).override_failure_message("no %s card" % kind).is_not_null()
	for key: RefKey in card.get_keys():
		if key.name == String(key_id):
			assert_bool(key.disabled).is_false()
			key.pressed.emit()
			await _runner.simulate_frames(1)
			return
	assert_bool(false).override_failure_message("no %s key on %s" % [key_id, kind]).is_true()


func test_the_frame_end_to_end() -> void:
	await _read_the_new_papers()
	await _hire_from_the_base()
	await _start_research_from_the_wire()
	await _answer_the_briefing()
	await _monitor_lights_during_a_dial()
	await _station_keys_reach_every_screen()


## The papers the Drone brought wait on the wire (owner, 2026-12-24): READ opens the Archive, and
## the card leaves when the last one is read.
func _read_the_new_papers() -> void:
	await _press(&"new_papers", &"read")
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("archive")
	for id: StringName in _sim().state.archive.received:
		_sim().submit(MarkDocumentReadCommand.create(id))
	_wire().refresh()
	assert_object(_wire().card_of(&"new_papers")).is_null()


## From the Base: the candidate card's REVIEW opens the candidate dossier on the Office desk
## (owner, 2026-12-16).
func _hire_from_the_base() -> void:
	_shell.frame.station_keys.get_key(&"base").pressed.emit()
	await _runner.simulate_frames(1)
	assert_str(String(_shell.view_switcher.current_station())).is_equal("base")
	await _press(&"candidate_waiting", &"review")
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("office")
	var node: GameView = _shell.view_switcher.get_view(ViewSwitcher.OFFICE)
	var view: OfficeView = node as OfficeView
	assert_bool(view.dossier.visible).is_true()


## A finished, powered lab with nothing to do: the lab idle card's TREE key (the one before
## the corner dismiss key) opens the Lab.
func _start_research_from_the_wire() -> void:
	var state: GameState = _sim().state
	var lab: RoomState = PowerFixture.lab(state)
	lab.build_ticks_left = 0
	lab.powered_on = true
	StaffFixture.fill(state, lab)
	EventBus.room_built.emit(lab.id)
	_shell.frame.alert_list.refresh()
	await _runner.simulate_frames(1)
	var card: WireCard = _wire().card_of(&"lab_idle")
	assert_object(card).is_not_null()
	assert_int(card.get_keys().size()).is_greater_equal(2)
	var first: RefKey = card.get_keys()[-2]
	assert_bool(first.disabled).is_false()
	first.pressed.emit()
	await _runner.simulate_frames(1)
	assert_str(String(_shell.view_switcher.current_view_id())).is_equal("research")
	var project: StringName = WireActions.research(state)[0].id
	assert_bool(_sim().submit(StartResearchCommand.create(project)).is_ok).is_true()
	_shell.frame.alert_list.refresh()
	await _runner.simulate_frames(1)


## The phone card's ANSWER starts the liaison's briefing, which has no offer any more
## (M14-02); it is read to the end and the checklist card is on the wire. From the Office: on the
## Ring overlay the call has its own plate, not a card.
func _answer_the_briefing() -> void:
	_shell.frame.station_keys.get_key(&"office").pressed.emit()
	await _runner.simulate_frames(1)
	await _press(&"phone_call", &"answer")
	var state: GameState = _sim().state
	assert_object(state.conversations.active).is_not_null()
	for guard: int in 20:
		if state.conversations.active == null:
			break
		_sim().submit(AdvanceConversationCommand.new())
	assert_object(state.conversations.active).is_null()
	assert_bool(OpeningChecklist.is_issued(state)).is_true()
	await _runner.simulate_frames(1)


## From the Office, a dial: the gate monitor shows the Ring dialling.
func _monitor_lights_during_a_dial() -> void:
	_shell.frame.station_keys.get_key(&"office").pressed.emit()
	await _runner.simulate_frames(2)
	var monitor: GateMonitor = _shell.frame.gate_monitor
	assert_bool(monitor.visible).is_true()
	assert_bool(monitor.is_live()).is_false()
	var state: GameState = _sim().state
	var world: StringName = state.address_book.entries[0].world_id
	var address: GateAddress = state.galaxy.address_of(world, state.galaxy.home().origin_glyph)
	state.power.stored_mwh = PowerRules.capacity_mwh(state)
	assert_bool(_sim().submit(DialCommand.create(address)).is_ok).is_true()
	await _runner.simulate_frames(2)
	assert_bool(monitor.is_live()).is_true()
	assert_int(monitor.current_look().phase).is_equal(RingLook.Phase.DIALING)


## Every old screen through a station key and its folders.
func _station_keys_reach_every_screen() -> void:
	var switcher: ViewSwitcher = _shell.view_switcher
	for view_id: StringName in switcher.get_view_ids():
		var station: StringName = switcher.station_of(view_id)
		_shell.frame.station_keys.get_key(station).pressed.emit()
		switcher.show_view(view_id)
		await _runner.simulate_frames(1)
		assert_str(String(switcher.current_view_id())).is_equal(String(view_id))
		assert_str(String(switcher.current_station())).is_equal(String(station))
