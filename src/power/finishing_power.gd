class_name FinishingPower
extends RefCounted
## The finishing-room rule (docs/content/m25-lean-start.md section 3; owner, 2026-12-12): a room
## that finishes building switches on when its draw fits the spare supply, and finishes off
## otherwise; nothing else changes, so charging never stops behind the player's back (a bank is
## on or off, and taking power from it would stop it whole). The player switches something off
## to run it. "Newest switchable rooms off first" (PowerSystem's shed) is left to losing a plant
## and to demolition; there banks go off first (lower_charging()).
## Posts room_finished_off(room id, need MW, spare MW) with power_allocation_changed().
## Bible: docs/content/m25-lean-start.md section 3


## Applies the rule to [param room] of [param state], which has just finished building. Call
## before PowerSystem.settle(), so the shed finds allocation already within supply.
static func switch_on(state: GameState, room: RoomState) -> void:
	var def: RoomDef = state.room_defs.get(room.def_id)
	if not PowerRules.has_switch(def) or def.power_output_mw > 0.0:
		return
	if not PowerRules.is_running(room, def):
		return
	var over: float = PowerRules.allocated_mw(state) - PowerRules.supply_mw(state)
	if over <= 0.0:
		return
	room.powered_on = false
	var spare: int = floori(PowerRules.spare_mw(state))
	state.events.post(&"room_finished_off", [room.id, ceili(def.power_draw_mw), spare])
	state.events.post(&"power_allocation_changed", [])


## Switches charging banks of [param state] off, newest first, until at least [param mw] is
## freed (a bank is on or off, never in between). Returns the MW it could not free (0 when
## charging covered it).
static func lower_charging(state: GameState, mw: int) -> int:
	var left: int = mw
	var banks: Array[StringName] = state.power.charge_rates.keys()
	banks.reverse()
	for room_id: StringName in banks:
		if left <= 0:
			break
		var room: RoomState = state.base.find_room(room_id)
		if room == null or not PowerRules.is_standing(room):
			continue
		if state.power.charge_rates[room_id] <= 0:
			continue
		state.power.charge_rates[room_id] = 0
		var def: RoomDef = state.room_defs.get(room.def_id)
		left -= PowerRules.max_charge_mw(state, def)
	return maxi(left, 0)
