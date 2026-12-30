## Tests for raids and strangers at the Ring (owner, 2026-12-30): strangers call only from Act 2,
## now and then, more often and more hostile in Act 3, from worlds the base knows; an open Ring
## lets in nothing, a specimen or a thief, a closed Shutter none of them; a staged raid stops at
## the closed Shutter at the eighth seal, or jams it open.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Incoming calls)
extends GdUnitTestSuite

const DAYS: int = 400
const RAID: StringName = &"incursion_test_theft"

var _state: GameState
var _events: Array[Array] = []


func before_test() -> void:
	_state = StoryFixture.state()
	for id: StringName in [RAID, StrangerRules.THIEF_DEF]:
		_state.incursion_defs[id] = load("res://data/incursions/%s.tres" % id)
	var entry := AddressEntry.new()
	entry.world_id = _state.galaxy.all_worlds()[0].id
	_state.address_book.entries.append(entry)
	_state.events.drain()


## How many strangers call in DAYS days, and how many of them are thieves.
func _calls() -> Vector2i:
	var seen: Vector2i = Vector2i.ZERO
	_state.gate.staged_calls = true
	_state.incursion.last_day.clear()
	for day: int in DAYS:
		_state.clock.tick += TimeMath.TICKS_PER_DAY
		StrangerRules.on_day(_state)
		if _state.gate.has_incoming():
			seen.x += 1
			if String(_state.gate.incoming_conversation).begins_with(StrangerRules.THIEF):
				seen.y += 1
			_state.gate.clear_incoming()
	return seen


func test_act_2_brings_a_few_and_act_3_more() -> void:
	assert_int(_calls().x).is_equal(0)
	_state.flags[Act1Rules.COMPLETE_FLAG] = true
	var act2: Vector2i = _calls()
	assert_int(act2.x).is_between(8, 35)
	assert_int(act2.y).is_equal(0)
	_state.flags[StrangerRules.ACT3_FLAG] = true
	var act3: Vector2i = _calls()
	assert_int(act3.x).is_greater(act2.x)
	assert_int(act3.y * 2).is_greater(act3.x)
	assert_float(IncursionRules.daily_chance(FactionRules.Attitude.HOSTILE, true)).is_greater(
		IncursionRules.daily_chance(FactionRules.Attitude.HOSTILE)
	)


func _ring(what: StringName) -> StringName:
	var world: StringName = _state.address_book.entries[0].world_id
	_state.gate.staged_calls = true
	IncomingCalls.ring(_state, StrangerRules.CALLER, StringName("%s:%s" % [what, world]))
	assert_str(String(IncomingCalls.origin(_state))).is_equal(String(world))
	return world


func test_an_empty_call_opens_the_ring_and_closes_again() -> void:
	var world: StringName = _ring(StrangerRules.EMPTY)
	IncomingCalls.resolve(_state)
	assert_str(String(_state.gate.connected_world_id)).is_equal(String(world))
	var data: Dictionary = JSON.parse_string(JSON.stringify(_state.gate.to_dict()))
	assert_array(GateState.validate_dict(data)).is_empty()
	_state.clock.tick += TeamContactRules.RETURN_TICKS
	assert_bool(StrangerRules.is_done(_state)).is_true()


func test_a_thief_comes_through_an_open_ring_only() -> void:
	_ring(StrangerRules.THIEF)
	_state.gate.shutter = GateState.Shutter.CLOSED
	IncomingCalls.resolve(_state)
	assert_bool(_state.incursion.is_active()).is_false()
	assert_int(_state.gate.mode).is_equal(GateState.RingMode.IDLE)
	_state.gate.shutter = GateState.Shutter.OPEN
	_ring(StrangerRules.THIEF)
	IncomingCalls.resolve(_state)
	assert_str(String(_state.incursion.def_id)).is_equal(String(StrangerRules.THIEF_DEF))
	assert_bool(IncomingCalls.is_jammed(_state)).is_true()


func test_a_raid_is_stopped_or_jams_the_shutter() -> void:
	_state.gate.staged_calls = true
	_state.power.stored_mwh = 150.0
	_state.gate.shutter = GateState.Shutter.CLOSED
	IncomingCalls.ring(_state, &"faction_ossar", RAID)
	IncomingCalls.resolve(_state)
	assert_bool(_state.incursion.is_active()).is_false()
	assert_float(_state.power.stored_mwh).is_equal(50.0)
	_state.gate.shutter = GateState.Shutter.OPEN
	IncomingCalls.ring(_state, &"faction_ossar", RAID)
	IncomingCalls.resolve(_state)
	assert_int(_state.incursion.phase).is_equal(IncursionState.Phase.WARNING)
	assert_bool(IncomingCalls.is_jammed(_state)).is_true()
	assert_bool(IncomingCalls.is_ring_free(_state)).is_false()
	IntruderRules.finish(_state)
	assert_bool(IncomingCalls.is_ring_free(_state)).is_true()
