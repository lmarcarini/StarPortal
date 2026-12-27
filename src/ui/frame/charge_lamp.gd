class_name ChargeLamp
extends RefCounted
## Whether the stored charge is enough to dial (pure): the light of the Ring's DIAL clamp. It is
## there once Gate calibration (S01) is
## done, and lit while the capacitors hold enough to dial the destination selected at the
## Gate; with none selected, the Address Book's cheapest address. Without S01 there is no lamp:
## the player is not told what a dial needs.
## Bible: docs/content/interface-reference.md section 4 (ring_hub)

## Lamp states: no lamp, dark, lit.
enum Look { NONE, DARK, LIT }

## need_mwh() when there is nothing to compare the charge with.
const NO_NEED: float = -1.0


## The MWh the lamp waits for: what a dial to [param selected] (null for none) needs, else the
## least any Address Book entry of [param state] needs, else [constant NO_NEED].
static func need_mwh(state: GameState, selected: GateAddress) -> float:
	if state.galaxy == null or state.balance == null:
		return NO_NEED
	if selected != null and selected.is_well_formed():
		return GateQueries.lock_energy_mwh(state, selected)
	var least: float = NO_NEED
	for entry: AddressEntry in state.address_book.entries:
		var address: GateAddress = DestinationText.address_of(entry)
		if not address.is_well_formed():
			continue
		var need: float = GateQueries.lock_energy_mwh(state, address)
		if least < 0.0 or need < least:
			least = need
	return least


## True when a dial needing [param need] MWh needs more than the capacitors of [param state] hold
## when full, and the player knows it (Gate calibration): waiting will not help, a bank will.
static func is_over_capacity(state: GameState, need: float) -> bool:
	if not ResearchPerks.has(state, ResearchPerks.GATE_CALIBRATION):
		return false
	var capacity: float = PowerRules.capacity_mwh(state)
	return capacity > 0.0 and need > capacity


## The lamp of [param state] for a dial needing [param need] MWh (need_mwh()).
static func look_of(state: GameState, need: float) -> Look:
	if not ResearchPerks.has(state, ResearchPerks.GATE_CALIBRATION):
		return Look.NONE
	if need < 0.0 or PowerRules.capacity_mwh(state) <= 0.0:
		return Look.DARK
	return Look.LIT if state.power.stored_mwh >= need else Look.DARK
