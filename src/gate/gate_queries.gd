class_name GateQueries
extends RefCounted
## Read-only answers about the Ring for commands and views: the charge a dial needs, how long
## until it is ready, earlier attempts at an address and the open wormhole's time left. Pure
## static over a GameState whose transient balance and galaxy are set (GameSetup sets them).
## Bible: gate-and-address-spec.md#dialing-outcomes-and-energy,
## gate-and-address-spec.md#player-tools, game-design.md#time-real-time-with-pause

## Share of the lock energy (in %) a dial to the first world (ScriptedTrip.WORLD_ID, whose
## address the liaison's second call hands over) needs: the opening's single bank charges
## slowly, and the first world felt far too costly (owner playtest 2026-12-10).
const FIRST_WORLD_CHARGE_PCT: int = 40


## Returns the energy in MWh the capacitors must hold to dial the well-formed
## [param address] from the home Ring, with the dial_cost_pct modifier (M4), cut to
## [constant FIRST_WORLD_CHARGE_PCT] % for the first world's address.
static func lock_energy_mwh(state: GameState, address: GateAddress) -> float:
	assert(state.galaxy != null and state.balance != null, "GateQueries: no galaxy or balance")
	if state.galaxy == null or state.balance == null:
		return 0.0
	var home_ly: Vector3i = state.galaxy.home().position_ly
	var energy: float = EnergyMath.lock_energy_mwh(
		address, home_ly, state.galaxy.anchors_ly(), state.balance
	)
	energy = ModifierRules.percent(state, &"dial_cost_pct", energy)
	if is_first_world(state, address):
		energy *= FIRST_WORLD_CHARGE_PCT / 100.0
	return energy


## True when the capacitors of [param state], even full, hold less than a dial to
## [param address] needs. False with no capacitors at all (that has its own reason).
static func is_over_capacity(state: GameState, address: GateAddress) -> bool:
	var capacity: float = PowerRules.capacity_mwh(state)
	return capacity > 0.0 and lock_energy_mwh(state, address) > capacity


## True when [param address] leads to the first world (ScriptedTrip.WORLD_ID).
static func is_first_world(state: GameState, address: GateAddress) -> bool:
	if address == null or state.galaxy == null:
		return false
	var world: WorldRecord = state.galaxy.find_by_coordinates(address.coordinates, address.origin)
	return world != null and world.id == ScriptedTrip.WORLD_ID


## Returns the ticks until the capacitors hold the lock energy of [param address] at the
## current charge rates less any open drain: 0 when they already do, -1 when they never will
## (the energy is above the capacity, or the net flow is not positive).
static func ticks_until_ready(state: GameState, address: GateAddress) -> int:
	var needed: float = lock_energy_mwh(state, address)
	var stored: float = state.power.stored_mwh
	if stored >= needed:
		return 0
	var sums: PackedFloat64Array = PowerRules.totals(state)
	if needed > PowerRules.capacity_of(state, sums):
		return -1
	var drain: float = PowerRules.drain_mw(state)
	var net: float = PowerRules.charge_mw_of(state, sums) - drain
	return PowerMath.ticks_until_mwh(stored, needed, net)


## Returns the ticks the open wormhole has left before it closes itself, counted from the
## clock's tick; 0 unless the Ring is LOCKED.
static func open_ticks_left(state: GameState) -> int:
	var gate: GateState = state.gate
	if gate.mode != GateState.RingMode.LOCKED or state.balance == null:
		return 0
	var open_for: int = state.clock.tick - gate.lock_started_tick
	return maxi(max_open_ticks(state) - open_for, 0)


## The faction holding the world the Ring is locked to (WorldRecord.controller), or &"".
static func locked_faction(state: GameState) -> StringName:
	if state.galaxy == null:
		return &""
	var record: WorldRecord = state.galaxy.get_world(state.gate.connected_world_id)
	return &"" if record == null else record.controller


## True when the player can hail: the base has the Ring radio (S18), the Ring is locked to a world
## with a controller or with people, and no conversation is running (m4-core-systems.md section 3).
static func can_hail(state: GameState) -> bool:
	if state.gate.mode != GateState.RingMode.LOCKED or state.conversations.active != null:
		return false
	if not ResearchPerks.has(state, ResearchPerks.RING_RADIO):
		return false
	if not locked_faction(state).is_empty():
		return true
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, state.gate.connected_world_id)
	return facts != null and facts.life == WorldDef.Life.PEOPLE


## The longest a wormhole stays open, in ticks (minutes): the balance plus the
## wormhole_minutes modifier (M4), and the steadiness the open wormhole got from the Control
## Room's analysts (GateState.steadiness); at least 1.
static func max_open_ticks(state: GameState) -> int:
	return open_ticks_at(state, state.gate.steadiness)


## The longest a wormhole of [param steadiness] % would stay open, in ticks; at least 1.
static func open_ticks_at(state: GameState, steadiness: int) -> int:
	var minutes: int = (
		state.balance.max_open_ticks + ModifierRules.total(state, &"wormhole_minutes")
	)
	minutes = minutes * (100 + ModifierRules.total(state, &"wormhole_open_pct")) / 100
	return maxi(1, minutes * (100 + steadiness) / 100)
