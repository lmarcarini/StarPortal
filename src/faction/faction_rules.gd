class_name FactionRules
extends RefCounted
## Pure rules of faction alignment: read the step, move it with a cause, meet a faction. A
## faction's alignment is one of five saved steps (location-record.md section 7); the
## Committee's is derived from Committee Confidence (whole points), changed through
## ConfidenceEvents with a story cause, so there is one system, not two.
## Bible: docs/content/location-record.md section 7; docs/content/m4-core-systems.md section 2

## The five alignment steps, saved directly (the Committee's is derived from Confidence).
enum Attitude { HOSTILE, UNFRIENDLY, NEUTRAL, FRIENDLY, ALLIED }

## Id of the Committee faction (its FactionDef has uses_confidence).
const COMMITTEE: StringName = &"faction_committee"
## Causes kept per faction.
const CAUSES_KEPT: int = 10
## Lowest Confidence (whole points) of the Committee's Neutral and Friendly.
const COMMITTEE_BANDS: Array[int] = [30, 70]
## Text key of each attitude, in enum order.
const ATTITUDE_KEYS: Array[StringName] = [
	&"ATTITUDE_HOSTILE",
	&"ATTITUDE_UNFRIENDLY",
	&"ATTITUDE_NEUTRAL",
	&"ATTITUDE_FRIENDLY",
	&"ATTITUDE_ALLIED",
]


## True when [param faction] has an alignment (the Committee always does).
static func is_known(state: GameState, faction: StringName) -> bool:
	return faction == COMMITTEE or state.factions.alignment.has(faction)


## The alignment of [param faction]: its saved step, Neutral for an unknown one; the Committee's
## from its Confidence bands (Unfriendly, Neutral or Friendly).
static func attitude(state: GameState, faction: StringName) -> Attitude:
	if faction == COMMITTEE:
		var value: int = confidence(state)
		if value >= COMMITTEE_BANDS[1]:
			return Attitude.FRIENDLY
		return Attitude.NEUTRAL if value >= COMMITTEE_BANDS[0] else Attitude.UNFRIENDLY
	var step: int = state.factions.alignment.get(faction, Attitude.NEUTRAL)
	return clampi(step, Attitude.HOSTILE, Attitude.ALLIED) as Attitude


## Committee Confidence in whole points (the Committee's standing).
static func confidence(state: GameState) -> int:
	return ConfidenceRules.whole(state.committee.confidence)


## Text key of [param value].
static func attitude_key(value: Attitude) -> StringName:
	return ATTITUDE_KEYS[clampi(value, 0, ATTITUDE_KEYS.size() - 1)]


## The highest step [param faction] can reach: Unfriendly for an Antagonist, else Allied.
static func top_step(state: GameState, faction: StringName) -> int:
	var def: FactionDef = state.faction_defs.get(faction)
	return Attitude.ALLIED if def == null else def.top_step()


## Moves [param faction] by [param delta] steps with [param cause_key] (a translation key) as
## the reason, one step at a time within Hostile..its top step (a rise never takes it down,
## even when it already stands above that top step): each step keeps a cause (the
## last ten) and posts alignment_changed, which writes a Log line and a wire card. The
## Committee moves Confidence by [param delta] whole points with a story cause instead.
## Returns the change applied; 0 for an unknown faction or no change.
static func change(state: GameState, faction: StringName, delta: int, cause_key: StringName) -> int:
	if not is_known(state, faction) or delta == 0:
		return 0
	if faction == COMMITTEE:
		return _change_confidence(state, delta, cause_key)
	var before: int = attitude(state, faction)
	var top: int = maxi(top_step(state, faction), before)
	var after: int = clampi(before + delta, Attitude.HOSTILE, top)
	var direction: int = signi(after - before)
	for step: int in absi(after - before):
		_step(state, faction, before + direction * (step + 1), direction, cause_key)
	return after - before


## Sets [param faction] to [param target] (debug): change() by the difference.
static func set_step(
	state: GameState, faction: StringName, target: int, cause_key: StringName
) -> int:
	return change(state, faction, target - attitude(state, faction), cause_key)


## Marks [param faction] met (once): posts faction_met, which writes a Log line. Returns true
## the first time.
static func meet(state: GameState, faction: StringName) -> bool:
	if faction.is_empty() or state.factions.met.has(faction):
		return false
	state.factions.met.append(faction)
	state.events.post(&"faction_met", [faction])
	return true


static func _step(
	state: GameState, faction: StringName, to: int, delta: int, cause_key: StringName
) -> void:
	state.factions.alignment[faction] = to
	var causes: Array = state.factions.causes.get(faction, [])
	causes.append({"tick": state.clock.tick, "delta": delta, "key": cause_key})
	while causes.size() > CAUSES_KEPT:
		causes.pop_front()
	state.factions.causes[faction] = causes
	state.events.post(&"alignment_changed", [faction, to, delta])


static func _change_confidence(state: GameState, delta: int, cause_key: StringName) -> int:
	var before: int = state.committee.confidence
	var change_tenths: int = delta * ConfidenceRules.TENTHS
	var after: int = ConfidenceRules.changed(before, change_tenths)
	if after == before:
		return 0
	ConfidenceEvents.raise(state, ConfidenceRules.STORY, cause_key, Vector2i(1, after - before))
	return ConfidenceRules.whole(after) - ConfidenceRules.whole(before)
