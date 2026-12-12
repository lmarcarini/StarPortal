class_name PowerSystem
extends SimSystem
## Runs the base's power each tick (docs/content/m2-base.md section 3), in this order:
## [br]1. Forgets the charge rate of a bank that is gone or being demolished.
## [br]2. Switches a newly completed Capacitor Bank on when its fixed rate fits the spare
## supply (off otherwise; a bank that is on always charges at its current rate, which research
## and artefacts may raise), and posts capacitors_installed(capacity) and
## notice_posted(&"capacitors_installed").
## [br]3. Keeps allocation within supply (docs/content/m26-staff-and-money.md section 3, supply
## drops take from charging first): if a plant went away (switched off or demolished), it
## switches banks off, newest first, until allocation fits, and only if zero charging is not enough
## switches the newest switchable rooms off; it posts power_allocation_changed() and, for a
## plant named as the cause, supply_dropped(plant id, total charge MW, rooms switched off). A room
## that just finished is handled first by FinishingPower (charging comes down for it; no room is
## switched off), so the shed does not touch it.
## [br]4. Charges the capacitors at the banks' rates less an open wormhole's drain, clamped to
## 0..capacity. The Ring never draws on the supply and the rooms never draw on the capacitors.
## Bible: docs/content/m2-base.md section 3, docs/content/m25-lean-start.md section 3,
## docs/content/m26-staff-and-money.md section 3,
## gate-and-address-spec.md#dialing-outcomes-and-energy

## Reason of the notice a completed bank posts (the game never pauses for it).
const NOTICE_REASON: StringName = &"capacitors_installed"

var _balance: BalanceConfig


func _init(balance: BalanceConfig) -> void:
	_balance = balance


## Returns the system id, &"power".
func get_id() -> StringName:
	return &"power"


## Runs one tick of power: banks, allocation, then charge. One pass over the rooms when
## nothing changed.
func tick(state: GameState) -> void:
	var sums: PackedFloat64Array = PowerRules.totals(state)
	if _needs_settling(state, sums):
		settle(state)
		sums = PowerRules.totals(state)
	var capacity: float = PowerRules.capacity_of(state, sums)
	var charge: float = PowerRules.charge_mw_of(state, sums)
	var net: float = charge - PowerRules.drain_mw(state)
	state.power.stored_mwh = PowerMath.step_stored_mwh(state.power.stored_mwh, capacity, net)


## Brings [param state]'s power back in line after rooms change: forgets gone banks, gives
## completed banks their rate, and sheds allocation above supply. Posts
## power_allocation_changed() only when something changed, and supply_dropped() when the shed
## acted and [param cause] (the plant that went away) is given. Called by this system each tick
## when needed, and by ConstructionSystem, DemolishRoomCommand and SwitchRoomCommand the moment
## rooms finish, start coming down or a plant goes off, so allocation never exceeds supply.
static func settle(state: GameState, cause: StringName = &"") -> void:
	_forget_lost_banks(state)
	_adopt_new_banks(state)
	var rooms_off: int = _shed(state)
	if rooms_off < 0:
		return
	if not cause.is_empty():
		var charge: int = roundi(PowerRules.charge_mw(state))
		state.events.post(&"supply_dropped", [cause, charge, rooms_off])
	state.events.post(&"power_allocation_changed", [])


## True when a bank was added or lost, or allocation is above supply.
static func _needs_settling(state: GameState, sums: PackedFloat64Array) -> bool:
	var rated: int = int(sums[PowerRules.RATED_BANKS])
	if rated != state.power.charge_rates.size() or rated != int(sums[PowerRules.BANKS]):
		return true
	var allocated: float = sums[PowerRules.DRAW] + PowerRules.charge_mw_of(state, sums)
	return allocated > sums[PowerRules.SUPPLY]


## Drops the charge rate of every bank that no longer stands.
static func _forget_lost_banks(state: GameState) -> void:
	for room_id: StringName in state.power.charge_rates.keys():
		var room: RoomState = state.base.find_room(room_id)
		if room == null or not PowerRules.is_standing(room):
			state.power.charge_rates.erase(room_id)


## Switches each standing bank without a charge rate on when its rate fits the spare supply,
## else leaves it off.
static func _adopt_new_banks(state: GameState) -> void:
	for room: RoomState in state.base.rooms:
		var def: RoomDef = state.room_defs.get(room.def_id)
		if not PowerRules.is_bank(def) or not PowerRules.is_standing(room):
			continue
		if state.power.charge_rates.has(room.id):
			continue
		var rate: int = PowerRules.max_charge_mw(state, def)
		state.power.charge_rates[room.id] = rate if rate <= PowerRules.spare_mw(state) else 0
		state.events.post(&"capacitors_installed", [PowerRules.capacity_mwh(state)])
		state.events.post(&"notice_posted", [NOTICE_REASON])
		state.events.post(&"power_allocation_changed", [])


## Fits allocation to supply: first switches stopped plants back on while supply is below the
## always-on load, then switches banks off (newest first) until it fits, then, only if
## zero charging is not enough, switches the newest switchable rooms off. Returns the rooms it
## switched off, or -1 when it changed nothing.
static func _shed(state: GameState) -> int:
	if PowerRules.allocated_mw(state) <= PowerRules.supply_mw(state):
		return -1
	_restart_plants(state)
	var over: float = PowerRules.allocated_mw(state) - PowerRules.supply_mw(state)
	if over > 0.0:
		FinishingPower.lower_charging(state, ceili(over))
	var rooms_off: int = 0
	var rooms: Array[RoomState] = state.base.rooms.duplicate()
	rooms.reverse()
	for room: RoomState in rooms:
		if PowerRules.allocated_mw(state) <= PowerRules.supply_mw(state):
			break
		var def: RoomDef = state.room_defs.get(room.def_id)
		if PowerRules.has_switch(def) and def.power_output_mw <= 0.0:
			if PowerRules.is_running(room, def):
				room.powered_on = false
				rooms_off += 1
	return rooms_off


## Switches stopped, standing plants back on, oldest first, while supply is below the
## always-on rooms' draw, unless the player has never started a plant (M14-01: the fresh base's
## plant waits for the player). Returns true when it switched any.
static func _restart_plants(state: GameState) -> bool:
	var changed: bool = false
	if state.flags.get(PlantHold.FLAG, false):
		return changed
	for room: RoomState in state.base.rooms:
		if PowerRules.supply_mw(state) >= _always_on_mw(state):
			return changed
		var def: RoomDef = state.room_defs.get(room.def_id)
		if def == null or def.power_output_mw <= 0.0 or room.powered_on:
			continue
		if PowerRules.is_standing(room):
			room.powered_on = true
			changed = true
	return changed


## MW drawn by the standing always-on rooms.
static func _always_on_mw(state: GameState) -> float:
	var total: float = 0.0
	for room: RoomState in state.base.rooms:
		var def: RoomDef = state.room_defs.get(room.def_id)
		if def != null and def.always_on and PowerRules.is_standing(room):
			total += def.power_draw_mw
	return total
