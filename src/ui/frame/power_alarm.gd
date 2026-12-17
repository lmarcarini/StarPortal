class_name PowerAlarm
extends RefCounted
## Whether the base's power is wrong enough to show on every station (owner, 2026-12-16): a
## blackout (no plant running, so nothing on mains works) or an overload (more switched on
## than the plants supply). Read from the state, pure. The top bar shows power only then.
## Bible: docs/content/interface-reference.md section 4 (top bar, blackout)

## No alarm.
const NONE: StringName = &""
## No plant running.
const BLACKOUT: StringName = &"blackout"
## Switched-on draw over supply.
const OVERLOAD: StringName = &"overload"


## The alarm of [param state]: BLACKOUT, OVERLOAD or NONE.
static func of(state: GameState) -> StringName:
	var supply: float = PowerRules.supply_mw(state)
	if supply <= 0.0:
		return BLACKOUT
	if PowerRules.allocated_mw(state) > supply + 0.001:
		return OVERLOAD
	return NONE


## True while no plant runs.
static func is_blackout(state: GameState) -> bool:
	return of(state) == BLACKOUT
