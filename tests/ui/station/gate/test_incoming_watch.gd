## Tests for an incoming call in the portal view (owner, 2026-12-30): a team that dials home opens
## the view with the clock held, its seals lock one by one, it walks out and only then its report
## opens, and the view closes after it; a Shutter fully closed by the eighth seal keeps the caller
## out, one still closing is thrown open, and the lever stops answering at the last seal; a view
## left early settles the call; the address screen says only what the Lab lets it.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Incoming calls)
extends GdUnitTestSuite

const Fixture := preload("res://tests/ui/gate_room_fixture.gd")
const Trip := preload("res://tests/expedition/expedition_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null
var _world: StringName = &""


func before_test() -> void:
	_simulation = Fixture.simulation()
	SimClock.start(_simulation)
	_holder = Control.new()
	_holder.size = Vector2(1920, 1080)
	_holder.theme = UiThemeBuilder.build(1.0)
	add_child(_holder)
	_view = VIEW.instantiate() as GateStationView
	_holder.add_child(_view)
	_view.setup(_simulation)
	_view.process_mode = Node.PROCESS_MODE_DISABLED
	for room: RoomState in _state().base.rooms:
		if room.def_id == StartingBase.GATE_ROOM_DEF:
			var item := InstallationState.new()
			item.def = ShutterRules.DEF_ID
			room.installations.append(item)


func after_test() -> void:
	SimClock.stop()
	_holder.free()


func _state() -> GameState:
	return _simulation.state


func _watch() -> IncomingWatch:
	return _view.find_child("IncomingWatch", true, false) as IncomingWatch


## A team at the far Ring dials home in the next tick.
func _call() -> ExpeditionState:
	_world = _state().galaxy.all_worlds()[0].id
	Trip.add_soldiers(_state())
	Trip.set_trip(_state(), ExpeditionState.Purpose.SCIENTIFIC, _world)
	var plan: ExpeditionState = _state().expedition
	TeamReturn.start(_state(), plan)
	SimClock.step_ticks(1)
	return plan


## Plays [param seconds] of the call and of the Ring.
func _play(seconds: float) -> void:
	for step: int in ceili(seconds / 0.1):
		_watch().advance(0.1)
		_view.get_ring_layer().advance(0.1)


## Seal damping (S26) gives longer to decide: 20 seconds for the eight seals instead of 12.
func test_seal_damping_slows_the_seals() -> void:
	_state().flags[ResearchPerks.SEAL_DAMPING] = true
	_call()
	_play(IncomingWatch.DAMPED_SECONDS * 3.0 + 0.2)
	assert_int(RingLook.of_state(_state()).seals).is_equal(3)


func test_a_team_walks_out_before_its_report() -> void:
	var plan: ExpeditionState = _call()
	assert_bool(_view.portal.visible).is_true()
	assert_bool(_state().clock.holds.has(PortalView.HOLD)).is_true()
	assert_bool(_view.portal.is_busy()).is_true()
	assert_int(RingLook.of_state(_state()).seals).is_equal(0)
	_play(IncomingWatch.SEAL_SECONDS * 3.0 + 0.2)
	assert_int(RingLook.of_state(_state()).seals).is_equal(3)
	assert_bool(plan.is_out()).is_true()
	_play(IncomingWatch.SEAL_SECONDS * 5.0)
	assert_int(_watch().get_stage()).is_equal(IncomingWatch.Stage.OPENING)
	assert_int(RingLook.of_state(_state()).phase).is_equal(RingLook.Phase.OPEN)
	_play(IncomingWatch.OPENING_SECONDS)
	assert_bool(plan.is_out()).is_false()
	assert_bool(_view.get_team_report().visible).is_false()
	_play(IncomingWatch.LONGEST)
	_view.get_team_report()._process(0.1)
	assert_bool(_view.get_team_report().visible).is_true()
	_play(1.0)
	assert_bool(_view.portal.visible).is_true()
	_view.get_team_report().close()
	_play(0.2)
	assert_bool(_view.portal.visible).is_false()
	assert_array(_state().clock.holds).is_empty()


func test_the_closed_shutter_keeps_them_out() -> void:
	var plan: ExpeditionState = _call()
	var desk: GateDeskLayer = _view.portal.get_desk_layer()
	assert_bool(desk.can_move_shutter()).is_true()
	desk.toggle_shutter()
	_play(IncomingWatch.SEAL_SECONDS * 8.0 + 0.2)
	assert_int(_watch().get_stage()).is_equal(IncomingWatch.Stage.AFTER)
	assert_bool(plan.is_out()).is_true()
	assert_int(plan.shut_out).is_equal(1)
	assert_str(_view.portal.call_line).is_equal("PORTAL_SHUT_OUT")
	_play(IncomingWatch.AFTER_SECONDS + 0.4)
	assert_bool(_view.portal.visible).is_false()


## A team in trouble dials home (FieldTrouble): let in, its leader talks while time is held.
func test_a_team_in_trouble_talks_once_the_ring_opens() -> void:
	_state().flags[ResearchPerks.RING_RADIO] = true
	_state().conversation_defs[FieldTrouble.RING_CONVERSATION] = load(
		"res://data/conversations/%s.tres" % FieldTrouble.RING_CONVERSATION
	)
	_world = _state().galaxy.all_worlds()[0].id
	Trip.add_soldiers(_state())
	Trip.set_trip(_state(), ExpeditionState.Purpose.SCIENTIFIC, _world)
	var plan: ExpeditionState = _state().expedition
	var leader: PersonState = _state().staff.find_person(plan.leader_id)
	var light: FieldEventDef.Setback = FieldEventDef.Setback.LIGHT
	plan.trouble = HeldTrouble.create(&"loose_scree", light, leader)
	FieldTrouble.tick(_state(), plan)
	SimClock.step_ticks(1)
	assert_int(_watch().get_stage()).is_equal(IncomingWatch.Stage.LOCKING)
	_play(IncomingWatch.SEAL_SECONDS * 8.0 + IncomingWatch.OPENING_SECONDS + 0.3)
	var active: ActiveConversation = _state().conversations.active
	assert_str(String(active.conversation)).is_equal(String(FieldTrouble.RING_CONVERSATION))
	assert_bool(leader.is_injured()).is_false()


func test_a_shutter_still_closing_is_thrown_open() -> void:
	var plan: ExpeditionState = _call()
	_play(IncomingWatch.SEAL_SECONDS * 7.0)
	_view.portal.get_desk_layer().toggle_shutter()
	assert_bool(ShutterRules.is_closed(_state())).is_true()
	_play(IncomingWatch.SEAL_SECONDS + 0.2)
	assert_bool(ShutterRules.is_closed(_state())).is_false()
	assert_bool(_view.portal.get_desk_layer().can_move_shutter()).is_false()
	_play(IncomingWatch.OPENING_SECONDS)
	assert_bool(plan.is_out()).is_false()


func test_a_view_left_early_settles_the_call() -> void:
	var plan: ExpeditionState = _call()
	_view.portal.leave()
	_play(0.1)
	assert_bool(plan.is_out()).is_false()
	assert_int(RingLook.call_seals).is_equal(RingLook.NO_CALL)


func test_the_address_screen_says_what_the_lab_lets_it() -> void:
	_call()
	var blind: CallerTrace = CallerTrace.of(_state(), 8)
	assert_array(blind.glyphs).contains_exactly([-1, -1, -1, -1, -1, -1, -1, -1])
	assert_int(blind.tone).is_equal(CallerTrace.Tone.WARNING)
	_state().flags[ResearchPerks.ORIGIN_TRACING] = true
	var traced: CallerTrace = CallerTrace.of(_state(), 8)
	assert_array(traced.glyphs).not_contains([-1])
	assert_int(traced.tone).is_equal(CallerTrace.Tone.WARNING)
	_state().flags[ResearchPerks.TEAM_SIGNATURE] = true
	assert_int(CallerTrace.of(_state(), 2).tone).is_equal(CallerTrace.Tone.WARNING)
	assert_int(CallerTrace.of(_state(), 3).tone).is_equal(CallerTrace.Tone.OURS)


func test_the_log_names_only_what_the_base_can_tell() -> void:
	var args: Array = [false, TeamContactRules.TEAM_CALLER, &"world_sill"]
	var entry: LogEntry = CallLog.entries(&"incoming_ended", args, _state(), 5)[0]
	assert_str(String(entry.world_id)).is_empty()
	assert_str(CallLog.line(entry.args, "SILL")).not_contains("SILL")
	_state().flags[ResearchPerks.ORIGIN_TRACING] = true
	entry = CallLog.entries(&"incoming_ended", args, _state(), 5)[0]
	assert_str(CallLog.line(entry.args, "SILL")).contains("SILL")
	_state().flags[ResearchPerks.TEAM_SIGNATURE] = true
	assert_array(CallLog.entries(&"incoming_ended", args, _state(), 5)).is_empty()
