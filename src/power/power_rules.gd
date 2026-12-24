class_name PowerRules
extends RefCounted
## Pure power rules over the base (docs/content/m2-base.md section 3): the plants' supply, the
## MW allocated to running rooms and to charging, the spare, the capacitors' capacity and the
## charge they gain per tick. Power works like FTL: a fixed supply shared out between rooms,
## never over-allocated. A room counts when it is built and not being demolished; an always-on
## room counts whatever its switch says. Digging and building sites draw nothing.
## Bible: game-design.md#base-building-and-power, docs/content/m2-base.md section 3

## Ticks in one in-game hour; a rate in MW moves rate / 60 MWh per tick.
const TICKS_PER_HOUR: float = 60.0
## Index of each total in totals().
const SUPPLY: int = 0
const DRAW: int = 1
const BANKS: int = 2
const RATED_BANKS: int = 3
const CHARGE: int = 4
## The bank_capacity_pct and charge_rate_pct modifiers.
const CAPACITY_CHANGE: int = 5
const CHARGE_CHANGE: int = 6


## True when [param room] is built and not being demolished.
static func is_standing(room: RoomState) -> bool:
	return room.is_built() and not room.is_demolishing()


## True when [param room] of [param def] is standing and running: always on, or switched on,
## and not damaged by intruders (M4c).
static func is_running(room: RoomState, def: RoomDef) -> bool:
	if def == null or not is_standing(room) or room.damaged:
		return false
	return def.always_on or room.powered_on


## True when [param def] is a Capacitor Bank: a room with a charge rate.
static func is_bank(def: RoomDef) -> bool:
	return def != null and def.max_charge_rate_mw > 0.0


## True when [param def] has an on/off switch: not always on, not a bank, and it draws or
## gives power (lifts, stairs and corridors have none).
static func has_switch(def: RoomDef) -> bool:
	if def == null or def.always_on or is_bank(def):
		return false
	return def.power_draw_mw > 0.0 or def.power_output_mw > 0.0


## [supply MW, running rooms' draw MW, standing banks, standing banks that have a charge
## rate, MW allocated to charging, the percent changes of capacity and of charging] for
## [param state], over powered_rooms() only. Cached on the PowerState (memory only) and summed
## again only when the powered rooms, a room's switch, build or demolition state
## (RoomState.revision), the charge rates or the modifiers change.
static func totals(state: GameState) -> PackedFloat64Array:
	var power: PowerState = state.power
	var modifiers: Dictionary[StringName, int] = ModifierRules.totals(state)
	var plant_bonus: int = modifiers.get(&"plant_output_mw", 0)
	var rate_change: int = modifiers.get(&"charge_rate_pct", 0)
	var rate_pct: float = 100.0 + rate_change
	var capacity_change: int = modifiers.get(&"bank_capacity_pct", 0)
	if (
		power.totals_revision == RoomState.revision
		and _gathered_for(state)
		and power.totals_rates == power.charge_rates
		and power.totals_plant_bonus == plant_bonus
		and power.totals_rate_pct == rate_pct
		and int(power.totals_cache[CAPACITY_CHANGE]) == capacity_change
	):
		return power.totals_cache
	var sums: PackedFloat64Array = _sum(state)
	power.totals_cache = sums
	power.totals_revision = RoomState.revision
	power.totals_rates = power.charge_rates.duplicate()
	power.totals_plant_bonus = plant_bonus
	power.totals_rate_pct = rate_pct
	return sums


## One pass over powered_rooms() for totals(), uncached.
static func _sum(state: GameState) -> PackedFloat64Array:
	var plant_bonus: float = float(ModifierRules.total(state, &"plant_output_mw"))
	var supply: float = 0.0
	var draw: float = 0.0
	var banks: float = 0.0
	var rated: float = 0.0
	var rates: Dictionary[StringName, int] = state.power.charge_rates
	var rooms: Array[RoomState] = powered_rooms(state)
	var defs: Array[RoomDef] = state.power.powered_defs_cache
	for index: int in rooms.size():
		var room: RoomState = rooms[index]
		if room.build_ticks_left > 0 or room.demolish_ticks_left > 0:
			continue
		var def: RoomDef = defs[index]
		if def.max_charge_rate_mw > 0.0:
			banks += 1.0
			if rates.has(room.id):
				rated += 1.0
		elif (def.always_on or room.powered_on) and not room.damaged:
			supply += def.power_output_mw
			if def.power_output_mw > 0.0:
				supply += plant_bonus
			draw += def.power_draw_mw
	var charge: float = _sum_charge(state, int(rated) == rates.size())
	var capacity_change: int = ModifierRules.total(state, &"bank_capacity_pct")
	var charge_change: int = ModifierRules.total(state, &"charge_rate_pct")
	return PackedFloat64Array([supply, draw, banks, rated, charge, capacity_change, charge_change])


## MW drawn for charging: each standing bank that is on (a saved rate above 0) draws its
## fixed bank_draw_mw(), whatever rate was saved. [param _all_standing] is kept for
## the cache's callers.
static func _sum_charge(state: GameState, _all_standing: bool) -> float:
	var total: float = 0.0
	for room_id: StringName in state.power.charge_rates:
		if state.power.charge_rates[room_id] <= 0:
			continue
		var room: RoomState = state.base.find_room(room_id)
		if room == null or not is_standing(room):
			continue
		var def: RoomDef = state.room_defs.get(room.def_id)
		total += bank_draw_mw(def)
	return total


## True when the powered_rooms() cache was gathered for [param state]'s current rooms and defs.
static func _gathered_for(state: GameState) -> bool:
	var base: BaseState = state.base
	var power: PowerState = state.power
	return (
		power.powered_rooms_count == base.rooms.size()
		and power.powered_rooms_next == base.next_room_number
		and power.powered_rooms_defs == state.room_defs.size()
		and power.powered_rooms_base == base.get_instance_id()
	)


## The rooms of [param state]'s base whose def gives, draws or stores power, built or not.
## Cached on the PowerState and gathered again only when rooms are added or removed (or the
## defs change); their switches and build state are read live. Gathering again also drops
## the cached totals().
static func powered_rooms(state: GameState) -> Array[RoomState]:
	var base: BaseState = state.base
	var power: PowerState = state.power
	if _gathered_for(state):
		return power.powered_rooms_cache
	var found: Array[RoomState] = []
	var found_defs: Array[RoomDef] = []
	for room: RoomState in base.rooms:
		var def: RoomDef = state.room_defs.get(room.def_id)
		if def == null:
			continue
		if def.power_output_mw > 0.0 or def.power_draw_mw > 0.0 or is_bank(def):
			found.append(room)
			found_defs.append(def)
	power.powered_rooms_cache = found
	power.powered_defs_cache = found_defs
	power.powered_rooms_base = base.get_instance_id()
	power.powered_rooms_count = base.rooms.size()
	power.powered_rooms_next = base.next_room_number
	power.powered_rooms_defs = state.room_defs.size()
	power.totals_revision = -1
	return found


## Supply in MW: the outputs of the running plants of [param state]'s base.
static func supply_mw(state: GameState) -> float:
	return totals(state)[SUPPLY]


## MW drawn by the running rooms (charging not included).
static func room_draw_mw(state: GameState) -> float:
	return totals(state)[DRAW]


## MW allocated to charging: the fixed rates of the standing banks that are on.
static func charge_mw(state: GameState) -> float:
	return charge_mw_of(state, totals(state))


## charge_mw() given [param state]'s [param sums] from totals(): the banks' draw with the
## charge_rate_pct modifier.
static func charge_mw_of(_state: GameState, sums: PackedFloat64Array) -> float:
	return sums[CHARGE] * (100.0 + sums[CHARGE_CHANGE]) / 100.0


## MW the banks that are on draw from the supply (no modifier): what charging allocates.
static func charge_draw_mw(state: GameState) -> float:
	return totals(state)[CHARGE]


## MW allocated in all: running rooms' draws plus charging.
static func allocated_mw(state: GameState) -> float:
	var sums: PackedFloat64Array = totals(state)
	return sums[DRAW] + sums[CHARGE]


## Spare MW: supply less allocated, never below 0.
static func spare_mw(state: GameState) -> float:
	var sums: PackedFloat64Array = totals(state)
	return maxf(sums[SUPPLY] - sums[DRAW] - sums[CHARGE], 0.0)


## Capacitor capacity in MWh: BalanceConfig.capacitor_bank_capacity_mwh per standing bank.
static func capacity_mwh(state: GameState) -> float:
	return capacity_of(state, totals(state))


## capacity_mwh() given [param state]'s [param sums] from totals().
static func capacity_of(state: GameState, sums: PackedFloat64Array) -> float:
	if state.balance == null:
		return 0.0
	var capacity: float = sums[BANKS] * state.balance.capacitor_bank_capacity_mwh
	return capacity * (100.0 + sums[CAPACITY_CHANGE]) / 100.0


## MWh per tick a charge rate of [param rate_mw] gives.
static func charge_per_tick_mwh(rate_mw: float) -> float:
	return rate_mw / TICKS_PER_HOUR


## Net MW flowing into the capacitors: charging less an open wormhole's drain.
static func net_flow_mw(state: GameState) -> float:
	return charge_mw(state) - drain_mw(state)


## The charge a bank of [param def] stores while it is on, in whole MW (MWh per hour), with
## the charge_rate_pct modifier (M4). Research makes a bank charge faster, not draw more:
## its draw stays bank_draw_mw().
static func max_charge_mw(state: GameState, def: RoomDef) -> int:
	return floori(ModifierRules.percent(state, &"charge_rate_pct", def.max_charge_rate_mw))


## The MW a bank of [param def] draws from the supply while it is on, in whole MW. A bank is
## either off (0) or drawing this much, like any other room's switch.
static func bank_draw_mw(def: RoomDef) -> int:
	return floori(def.max_charge_rate_mw)


## True when bank [param room] is switched on (charging at its rate).
static func is_bank_on(state: GameState, room: RoomState) -> bool:
	return state.power.charge_rates.get(room.id, 0) > 0


## True when the player can switch [param def] on and off: a room with a switch, or a bank.
static func is_switchable(def: RoomDef) -> bool:
	return has_switch(def) or is_bank(def)


## True when [param room] of [param def] is switched on: a bank that charges, else its switch.
static func is_switched_on(state: GameState, room: RoomState, def: RoomDef) -> bool:
	if is_bank(def):
		return is_bank_on(state, room)
	return room.powered_on


## MW a room of [param def] draws while on: a bank's rate, else the room's draw.
static func switch_mw(_state: GameState, def: RoomDef) -> float:
	if is_bank(def):
		return float(bank_draw_mw(def))
	return def.power_draw_mw


## The open wormhole's drain in MW with the dial_cost_pct modifier (M4); 0 while not drawing.
static func drain_mw(state: GameState) -> float:
	var drain: float = PowerMath.drain_mw(state.gate, state.balance)
	if drain <= 0.0:
		return drain
	return ModifierRules.percent(state, &"dial_cost_pct", drain)
