## The Ring overlay on every station: its parts sit on layout.json's regions and never overlap,
## the clamps reach the stations, the arc and DIAL follow the charge, the phone shows only while
## it rings, and alerts are discs.
## Bible: docs/content/interface-reference.md section 4
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null


func before_test() -> void:
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 4
	ClassicStart.use_in_shell()
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()
	_shell.view_switcher.show_station(&"base")
	await _runner.simulate_frames(2)


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()


func _state() -> GameState:
	return SimClock.simulation.state


func test_every_station_fills_the_window_under_the_ring() -> void:
	PowerFixture.lab(_state())
	for station: StringName in ViewSwitcher.STATION_ORDER:
		_shell.view_switcher.show_station(station)
		await _runner.simulate_frames(2)
		assert_bool(_shell.frame.ring.visible).is_true()
		assert_vector(_shell.view_switcher.position).is_equal(Vector2.ZERO)
		assert_vector(_shell.view_switcher.size).is_equal(_shell.frame.size)


func test_regions_match_layout_json() -> void:
	var layout: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://docs/reference/layout.json")
	)
	for id: StringName in RingLayout.REGIONS:
		var key: String = "ring_hub" if id == &"ring" else "ring_" + String(id)
		var want: Dictionary = layout[key]
		_assert_region(want, RingLayout.REGIONS[id])
	for id: StringName in GateLayout.REGIONS:
		var want: Dictionary = layout[String(id)]
		_assert_region(want, GateLayout.REGIONS[id])
	for id: StringName in BaseLayout.REGIONS:
		var want: Dictionary = layout[String(id)]
		_assert_region(want, BaseLayout.REGIONS[id])
	for id: StringName in DeskLayout.REGIONS:
		var want: Dictionary = layout["desk_" + String(id)]
		_assert_region(want, DeskLayout.REGIONS[id])


func _assert_region(want: Dictionary, got: Rect2) -> void:
	var x: float = want["x"]
	var y: float = want["y"]
	var w: float = want["w"]
	var h: float = want["h"]
	assert_that(got).is_equal(Rect2(x, y, w, h))


func test_nothing_overlaps_and_wider_windows_only_add_space() -> void:
	var tray: Rect2 = BaseLayout.REGIONS[&"base_console_tray"]
	for width: float in [1920.0, 2560.0]:
		var ring: Rect2 = RingLayout.region(&"ring", width)
		assert_float(ring.get_center().x).is_equal_approx(width * 0.5, 0.5)
		assert_bool(ring.intersects(tray)).is_false()
		assert_bool(ring.intersects(BaseLayout.region(&"base_levels", width))).is_false()
		assert_float(RingLayout.region(&"speed", width).end.x).is_equal_approx(width - 16.0, 0.5)
		var boxes: Array[Rect2] = []
		for place: int in RingLayout.LENSES.size():
			var box: Rect2 = RingLayout.clamp_box(place)
			box.position += RingLayout.centre(width)
			assert_bool(box.intersects(tray)).is_false()
			for other: Rect2 in boxes:
				assert_bool(box.intersects(other)).is_false()
			boxes.append(box)


func test_the_gate_leaves_the_ring_and_the_other_parts_clear() -> void:
	for width: float in [1920.0, 2560.0]:
		var boxes: Array[Rect2] = [
			RingLayout.region(&"ring", width),
			RingLayout.region(&"alerts", width),
			RingLayout.region(&"call", width)
		]
		for id: StringName in GateLayout.REGIONS:
			var box: Rect2 = GateLayout.region(id, width)
			assert_bool(Rect2(0, 0, width, 1080).encloses(box)).is_true()
			for other: Rect2 in boxes:
				assert_bool(box.intersects(other)).is_false()
			boxes.append(box)
		var key: Rect2 = GateLayout.region(&"ring_gate_dial", width)
		assert_float(key.get_center().x).is_equal_approx(width * 0.5, 0.5)


func test_the_desk_leaves_the_ring_and_the_other_parts_clear() -> void:
	for width: float in [1920.0, 2560.0]:
		var parts: Array[Rect2] = [
			RingLayout.region(&"ring", width),
			RingLayout.region(&"call", width),
			RingLayout.region(&"speed", width),
			RingLayout.region(&"readings", width)
		]
		for id: StringName in DeskLayout.REGIONS:
			var box: Rect2 = DeskLayout.region(id, width)
			assert_bool(Rect2(0, 0, width, 1080).encloses(box)).is_true()
			if id != &"tabs":
				# A folder leaves the strip at its top to the key and its dividers, on the left.
				var strip: Rect2 = Rect2(box.position, Vector2(DeskLayout.TABS_END, 66.0))
				for part: Rect2 in parts:
					assert_bool(strip.intersects(part)).override_failure_message(id).is_false()
				box = box.grow_side(SIDE_TOP, -DeskLayout.FOLDER_INSET.y)
			for part: Rect2 in parts:
				assert_bool(box.intersects(part)).override_failure_message(id).is_false()
		var tabs: Rect2 = DeskLayout.region(&"tabs", width)
		assert_float(tabs.end.x).is_equal(width)


func test_the_gate_puts_its_own_key_on_the_top_clamp() -> void:
	var ring: RingHub = _shell.frame.ring
	assert_bool(ring.dial_key.visible).is_true()
	_shell.view_switcher.show_station(&"gate")
	await _runner.simulate_frames(2)
	assert_bool(ring.dial_key.visible).is_false()
	assert_bool(_shell.get_focus_order().has(ring.dial_key)).is_false()
	_shell.view_switcher.show_station(&"base")
	await _runner.simulate_frames(2)
	assert_bool(ring.dial_key.visible).is_true()


func test_the_arc_marks_the_need_and_the_hover_the_drain() -> void:
	var state: GameState = _state()
	var ring: RingHub = _shell.frame.ring
	PowerFixture.add_bank(state, 0)
	ring.show_state(state, ChargeLamp.Look.NONE, "", 50.0)
	assert_float(ring.need_share()).is_equal(-1.0)
	ring.show_state(state, ChargeLamp.Look.DARK, "", PowerRules.capacity_mwh(state) * 0.5)
	assert_float(ring.need_share()).is_equal_approx(0.5, 0.01)
	assert_str(ring.drain_text()).is_empty()
	state.gate.mode = GateState.RingMode.LOCKED
	assert_str(ring.drain_text()).contains(str(roundi(PowerRules.drain_mw(state))))


func test_the_clamps_reach_the_stations_and_the_ring_opens_the_gate() -> void:
	var frame: Frame = _shell.frame
	assert_bool(frame.station_keys.is_current(&"base")).is_true()
	frame.station_keys.get_key(&"office").pressed.emit()
	await _runner.simulate_frames(2)
	assert_str(String(_shell.view_switcher.current_station())).is_equal("office")
	_shell.view_switcher.show_station(&"base")
	frame.ring.dial_key.pressed.emit()
	await _runner.simulate_frames(2)
	assert_str(String(_shell.view_switcher.current_station())).is_equal("gate")


func test_the_ring_is_in_the_focus_order() -> void:
	var buttons: Array[Button] = _shell.get_focus_order()
	for key: Button in _shell.frame.ring.get_buttons():
		assert_bool(buttons.has(key)).is_true()
	assert_bool(buttons.has(_shell.frame.speed_plate.pause_key)).is_true()


func test_the_arc_and_dial_follow_the_charge() -> void:
	var state: GameState = _state()
	PowerFixture.add_bank(state, 0)
	ResearchSystem.finish(state, state.research_defs[&"gate_calibration"], &"")
	state.power.stored_mwh = PowerRules.capacity_mwh(state)
	var address: GateAddress = state.galaxy.address_of(
		ScriptedTrip.WORLD_ID, state.galaxy.home().origin_glyph
	)
	_shell.frame.resources_plate.set_dial_target(address)
	_shell.frame.refresh()
	assert_float(_shell.frame.ring.charge_share()).is_equal_approx(1.0, 0.001)
	assert_bool(_shell.frame.ring.is_ready_to_dial()).is_true()
	state.power.stored_mwh = 0.0
	EventBus.tick_advanced.emit(state.clock.tick)
	assert_float(_shell.frame.ring.charge_share()).is_equal(0.0)
	assert_bool(_shell.frame.ring.is_ready_to_dial()).is_false()


func test_the_phone_shows_only_while_it_rings_with_a_face() -> void:
	var frame: Frame = _shell.frame
	_state().factions.pending.clear()
	frame.refresh()
	assert_bool(frame.call_plate.visible).is_false()
	var contact: PendingContact = PendingContact.new()
	contact.faction = CallerRules.CALLER_ID
	contact.conversation = CallerRules.CONVERSATION
	contact.channel = &"phone"
	_state().factions.pending.append(contact)
	EventBus.contact_pending.emit(CallerRules.CALLER_ID)
	assert_bool(frame.call_plate.visible).is_true()
	assert_object(CallFace.caller_of(_state())).is_not_null()
	assert_object(frame.wire.card_of(&"phone_call")).is_null()
	_state().factions.pending.clear()
	EventBus.contact_pending.emit(CallerRules.CALLER_ID)
	assert_bool(frame.call_plate.visible).is_false()
	assert_object(CallFace.caller_of(_state())).is_null()


func test_alerts_are_discs_and_the_first_is_open() -> void:
	var state: GameState = _state()
	state.gate.incoming_faction = &"faction_kindred"
	state.gate.incoming_until_tick = state.clock.tick + 100
	EventBus.incoming_wormhole.emit(&"faction_kindred")
	await _runner.simulate_frames(2)
	var cards: Array[WireCard] = _shell.frame.wire.get_card_nodes()
	assert_int(cards.size()).is_greater(0)
	for i: int in cards.size():
		assert_bool(cards[i].is_open()).is_equal(i == 0)
	for key: RefKey in cards[0].get_keys():
		assert_bool(WireCard.is_shown(key)).is_true()
		assert_float(key.position.x + key.size.x).is_less_equal(WireCard.ROW.x)


## A folded card's keys can still be reached with the keyboard: focus opens the card.
func test_focus_opens_a_folded_card() -> void:
	_state().budget.funds_k = -50
	_shell.frame.alert_list.refresh()
	await _runner.simulate_frames(2)
	var cards: Array[WireCard] = _shell.frame.wire.get_card_nodes()
	assert_int(cards.size()).is_greater(1)
	var key: RefKey = cards[1].get_keys()[0]
	assert_bool(WireCard.is_shown(key)).is_false()
	assert_bool(_shell.get_focus_order().has(key)).is_true()
	key.grab_focus()
	assert_bool(cards[1].is_open()).is_true()
	assert_bool(WireCard.is_shown(key)).is_true()


func test_speed_and_settings_stand_top_right() -> void:
	var plate: SpeedPlate = _shell.frame.speed_plate
	assert_float(plate.position.x).is_greater(1500.0)
	assert_float(plate.position.y).is_less(40.0)
	for key: Button in plate.get_buttons():
		assert_bool(Rect2(Vector2.ZERO, plate.size).encloses(key.get_rect())).is_true()


## Owner playtest 2026-12-27: with Gate calibration, an address the bank can never hold turns the
## arc red and the hover says so; without it nothing gives the cost away.
func test_the_arc_turns_red_when_the_bank_is_too_small() -> void:
	var state: GameState = _state()
	PowerFixture.add_bank(state, 0)
	state.balance = state.balance.duplicate() as BalanceConfig
	state.balance.capacitor_bank_capacity_mwh = 0.5
	state.power.stored_mwh = PowerRules.capacity_mwh(state)
	var address: GateAddress = state.galaxy.address_of(
		ScriptedTrip.WORLD_ID, state.galaxy.home().origin_glyph
	)
	_shell.frame.resources_plate.set_dial_target(address)
	_shell.frame.refresh()
	assert_bool(_shell.frame.ring.is_over_capacity()).is_false()
	ResearchSystem.finish(state, state.research_defs[&"gate_calibration"], &"")
	_shell.frame.refresh()
	assert_bool(_shell.frame.ring.is_over_capacity()).is_true()
	assert_str(_shell.frame.resources_plate.get_charge_hint()).contains("Capacitor")
