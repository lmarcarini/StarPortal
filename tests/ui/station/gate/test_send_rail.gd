## Tests for the send rail: the station's own never shows and ignores the keys 1 to 5 (owner
## 2026-12-20: the keys are in the portal view), each key submits its command (operating the gate
## first), refusals become hover reasons, an answered incoming wormhole shows only HAIL and
## STAND BY stands by. Once a
## team is out TEAM becomes HAIL TEAM (M9-06): AWAY opens the hail, MISSING the distress
## conversation, elsewhere it says why; HAIL is only for a world with people.
## Bible: docs/content/interface-rethink.md section 4; m9-expeditions-first.md section 7
extends GdUnitTestSuite

const Fixture := preload("res://tests/ui/gate_room_fixture.gd")
const DialFixture := preload("res://tests/gate/dial_fixture.gd")
const RescueFixture := preload("res://tests/expedition/rescue_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null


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


func after_test() -> void:
	SimClock.stop()
	_holder.free()


func _lock() -> void:
	var address: GateAddress = Fixture.address_for(_simulation.state, DialOutcome.Kind.LOCK)
	_simulation.submit(DialCommand.create(address))
	for i: int in _simulation.state.balance.dial_duration_ticks + 1:
		_simulation.advance_tick()
	_view.get_rail().refresh()


## Owner 2026-12-20: back on the station with the wormhole still open, no send keys show.
func test_the_station_rail_never_shows() -> void:
	assert_bool(_view.get_rail().visible).is_false()
	_lock()
	assert_bool(_view.get_rail().visible).is_false()
	assert_bool(_view.portal.visible).is_false()


## Nor do the keys 1 to 5 press the hidden keys from the station.
func test_the_station_rail_ignores_the_number_keys() -> void:
	_lock()
	var press: InputEventAction = InputEventAction.new()
	press.action = SendRail.RAIL_ACTIONS[0]
	press.pressed = true
	_view.get_rail()._unhandled_input(press)
	assert_bool(_simulation.state.gate.operating).is_false()
	(
		assert_bool(
			_simulation.state.worlds.is_horizon_record_taken(
				_simulation.state.gate.connected_world_id
			)
		)
		. is_false()
	)


## One DRONE key replaces CAMERA, CANISTER and MOTH (M11-04): it operates the gate and flies the
## Drone at once (2026-12-13), which is back in the bay and ready again.
func test_drone_key_operates_and_launches() -> void:
	_lock()
	assert_array(SendRailRules.KEYS).is_equal([&"drone", &"team", &"hail"])
	_view.get_rail().press(&"drone")
	var state: GameState = _simulation.state
	assert_bool(state.gate.operating).is_true()
	assert_bool(state.worlds.is_horizon_record_taken(state.gate.connected_world_id)).is_true()
	_view.get_rail().refresh()
	assert_int(_view.get_rail().get_key(&"drone").get_state()).is_equal(IconKey.KeyState.READY)


func test_team_unavailable_with_reason() -> void:
	_lock()
	var key: IconKey = _view.get_rail().get_key(&"team")
	assert_int(key.get_state()).is_equal(IconKey.KeyState.UNAVAILABLE)
	var card: HoverCard = key.find_child("HoverCard", false, false) as HoverCard
	assert_str(card.get_text()).is_not_empty()


func test_incoming_shows_only_hail() -> void:
	_simulation.state.gate.mode = GateState.RingMode.LOCKED
	_simulation.state.gate.incoming_faction = &"faction_x"
	for look: SendRailRules.KeyLook in SendRailRules.looks(_simulation.state):
		if look.id != &"hail":
			assert_bool(look.shown).is_false()


func test_stand_by() -> void:
	_lock()
	_view.get_rail().press(&"drone")
	_view.get_rail().stand_by()
	assert_bool(_simulation.state.gate.operating).is_false()
	assert_int(_simulation.state.gate.mode).is_equal(GateState.RingMode.LOCKED)


## Puts a team out on the locked world in [param mode] (the team is the start crew's scientist).
func _team_out(mode: ExpeditionState.Mode) -> void:
	var state: GameState = _simulation.state
	RescueFixture.load_team_conversations(state)
	var scientist: PersonState = null
	for person: PersonState in state.staff.people:
		if person.role == StartingStaff.SCIENTIST:
			scientist = person
	var pick: TeamPick = TeamPick.create(scientist.id)
	var purpose: ExpeditionState.Purpose = ExpeditionState.Purpose.SCIENTIFIC
	state.expedition.depart(pick, state.gate.connected_world_id, purpose, state.clock.tick)
	state.expedition.number = state.expeditions.take_number()
	state.expedition.mode = mode
	if mode == ExpeditionState.Mode.MISSING:
		state.expedition.day_results.append(ExpeditionState.DAY_MISSED)
		state.expedition.missed_tick = state.clock.tick
	_view.get_rail().refresh()


func test_team_becomes_hail_team_and_hails_an_away_team() -> void:
	_lock()
	_team_out(ExpeditionState.Mode.AWAY)
	var key: IconKey = _view.get_rail().get_key(&"team")
	assert_str(String(key.icon_id)).is_equal("hail")
	assert_str(key.label).is_equal("STATION_RAIL_HAIL_TEAM")
	assert_int(key.get_state()).is_equal(IconKey.KeyState.READY)
	_view.get_rail().press(&"team")
	var active: ActiveConversation = _simulation.state.conversations.active
	assert_str(String(active.conversation)).is_equal(String(TeamContactRules.HAIL_CONVERSATION))
	assert_array(TeamContactRules.open_orders(_simulation.state)).is_equal(
		[
			TeamContactRules.Order.CARRY_ON,
			TeamContactRules.Order.COME_HOME,
			TeamContactRules.Order.STAY_LONGER
		]
	)


func test_hail_team_on_a_missing_team_offers_come_through() -> void:
	_lock()
	_team_out(ExpeditionState.Mode.MISSING)
	_view.get_rail().press(&"team")
	var active: ActiveConversation = _simulation.state.conversations.active
	assert_str(String(active.conversation)).is_equal(String(TeamContactRules.CALL_CONVERSATION))
	var come: OrderTeamCommand = OrderTeamCommand.create(TeamContactRules.Order.COME_THROUGH)
	assert_bool(_simulation.submit(come).is_ok).is_true()
	assert_int(_simulation.state.expedition.signal_tick).is_equal(_simulation.state.clock.tick)


## One team per address (M10-03): a team on another world leaves this world's key SEND TEAM.
func test_team_elsewhere_leaves_send_team() -> void:
	_lock()
	_team_out(ExpeditionState.Mode.AWAY)
	_simulation.state.expedition.world_id = &"world_far_away"
	_view.get_rail().refresh()
	assert_str(String(_view.get_rail().get_key(&"team").icon_id)).is_equal("team")
	assert_bool(SendRailRules.team_is_hail(_simulation.state)).is_false()
	var look: SendRailRules.KeyLook = SendRailRules.team(_simulation.state)
	assert_str(String(look.label)).is_not_equal("STATION_RAIL_HAIL_TEAM")


func test_team_key_is_team_again_with_nobody_out() -> void:
	_lock()
	_team_out(ExpeditionState.Mode.AWAY)
	_simulation.state.expedition.clear()
	_view.get_rail().refresh()
	assert_str(String(_view.get_rail().get_key(&"team").icon_id)).is_equal("team")


func test_hail_key_is_only_for_people() -> void:
	_lock()
	var look: SendRailRules.KeyLook = SendRailRules.hail(_simulation.state)
	assert_bool(look.shown).is_equal(GateQueries.can_hail(_simulation.state))
	_team_out(ExpeditionState.Mode.AWAY)
	assert_bool(SendRailRules.hail(_simulation.state).shown).is_equal(look.shown)
	assert_bool(SendRailRules.KEYS.has(&"console")).is_false()
