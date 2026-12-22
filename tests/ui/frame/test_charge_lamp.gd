## The top bar's power and charge readouts and the charge lamp (S01 Gate calibration).
## Bible: docs/content/interface-reference.md section 4 (top_resources)
extends GdUnitTestSuite

var _state: GameState = null


func before_test() -> void:
	var built: Result = GameSetup.build_new(
		ClassicStart.new_game(11, Registry.balance()), GameDefs.from_registry(Registry)
	)
	var simulation: Simulation = built.value
	_state = simulation.state
	_state.address_book.entries.clear()


func _calibrate() -> void:
	ResearchSystem.finish(_state, _state.research_defs[&"gate_calibration"], &"")


func _address(world_id: StringName) -> GateAddress:
	return _state.galaxy.address_of(world_id, _state.galaxy.home().origin_glyph)


func test_readouts_are_allocated_over_supply_and_stored_over_capacity() -> void:
	PowerFixture.add_bank(_state, 0)
	_state.power.stored_mwh = 214.9
	var capacity: int = roundi(PowerRules.capacity_mwh(_state))
	assert_str(TopBarText.charge_text(_state)).is_equal("214/%d" % capacity)
	var used: int = roundi(PowerRules.allocated_mw(_state))
	var supply: int = roundi(PowerRules.supply_mw(_state))
	assert_str(TopBarText.power_text(_state)).is_equal("%d/%d" % [used, supply])


func test_power_is_red_only_while_the_power_is_wrong() -> void:
	assert_that(ResourceCell.of(_state)[2].value_ink).is_equal(RefPaint.TEXT)
	for room: RoomState in _state.base.rooms:
		if _state.room_defs[room.def_id].power_output_mw > 0.0:
			room.powered_on = false
	assert_that(ResourceCell.of(_state)[2].value_ink).is_equal(RefPaint.RED)


func test_no_lamp_before_gate_calibration() -> void:
	PowerFixture.add_bank(_state, 0)
	_state.power.stored_mwh = 400.0
	assert_int(ChargeLamp.look_of(_state, 10.0)).is_equal(ChargeLamp.Look.NONE)
	_calibrate()
	assert_int(ChargeLamp.look_of(_state, 10.0)).is_equal(ChargeLamp.Look.LIT)


func test_the_lamp_lights_at_exactly_the_charge_a_dial_needs() -> void:
	PowerFixture.add_bank(_state, 0)
	_calibrate()
	var need: float = ChargeLamp.need_mwh(_state, _address(ScriptedTrip.WORLD_ID))
	_state.power.stored_mwh = need - 0.01
	assert_int(ChargeLamp.look_of(_state, need)).is_equal(ChargeLamp.Look.DARK)
	_state.power.stored_mwh = need
	assert_int(ChargeLamp.look_of(_state, need)).is_equal(ChargeLamp.Look.LIT)


func test_with_nothing_to_dial_the_lamp_stays_dark() -> void:
	PowerFixture.add_bank(_state, 0)
	_calibrate()
	_state.power.stored_mwh = 400.0
	var need: float = ChargeLamp.need_mwh(_state, null)
	assert_float(need).is_equal(ChargeLamp.NO_NEED)
	assert_int(ChargeLamp.look_of(_state, need)).is_equal(ChargeLamp.Look.DARK)


## With nothing selected the lamp waits for the cheapest address in the book.
func test_without_a_selection_the_cheapest_known_address_counts() -> void:
	var least: float = INF
	for world: WorldRecord in _state.galaxy.all_worlds().slice(0, 6):
		if world.id == _state.galaxy.home().id:
			continue
		var address: GateAddress = _address(world.id)
		_state.address_book.entries.append(
			AddressEntry.create(address.key(), AddressEntry.Source.DOCUMENT, &"doc_x")
		)
		least = minf(least, GateQueries.lock_energy_mwh(_state, address))
	assert_float(ChargeLamp.need_mwh(_state, null)).is_equal_approx(least, 0.001)
