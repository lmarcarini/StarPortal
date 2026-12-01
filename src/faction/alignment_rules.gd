class_name AlignmentRules
extends RefCounted
## The faction traits at work (location-record.md section 7): requests' outcomes move factions
## a step unless they are Steadfast; a Receptive faction gains one step from the first Contact
## trip to its world; a Territorial one loses a step to an uninvited Survey (today's Military
## purpose) or Salvage trip on its world. Each move goes through FactionRules.change(), so an
## Antagonist never rises above Unfriendly. Call only from Command.apply() or SimSystem.tick().
## Bible: docs/content/location-record.md section 7

## Cause key of a request's outcome.
const REQUEST_CAUSE: StringName = &"CAUSE_REQUEST"
## Cause key of a Receptive faction's Contact step.
const CONTACT_CAUSE: StringName = &"CAUSE_TEAM_CONTACT"
## Cause key of a Territorial faction's lost step.
const TRESPASS_CAUSE: StringName = &"CAUSE_TEAM_TRESPASS"


## True when [param faction] has [param value] among its traits (false when unknown).
static func has_trait(state: GameState, faction: StringName, value: FactionDef.Trait) -> bool:
	var def: FactionDef = state.faction_defs.get(faction)
	return def != null and def.has_trait(value)


## Applies a request's [param moves] (faction id -> steps), in id order; a Steadfast faction
## ignores them. Returns the steps applied in all.
static func apply_request_moves(state: GameState, moves: Dictionary[StringName, int]) -> int:
	var ids: Array = moves.keys()
	IdOrder.sort(ids)
	var applied: int = 0
	for faction: StringName in ids:
		if has_trait(state, faction, FactionDef.Trait.STEADFAST):
			continue
		applied += absi(FactionRules.change(state, faction, moves[faction], REQUEST_CAUSE))
	return applied


## A Contact trip reached [param faction]'s world: a Receptive faction gains one step, the
## first time only (saved in contact_gained). True when it moved.
static func contact_trip(state: GameState, faction: StringName) -> bool:
	if not has_trait(state, faction, FactionDef.Trait.RECEPTIVE):
		return false
	if state.factions.contact_gained.has(faction):
		return false
	state.factions.contact_gained.append(faction)
	return FactionRules.change(state, faction, 1, CONTACT_CAUSE) != 0


## A team with [param purpose] went to [param world_id]: when the world's controller is
## Territorial, the purpose intrudes and the team was not invited (the faction is below
## Friendly), the faction loses a step. True when it moved.
static func team_trip(state: GameState, world_id: StringName, purpose: int) -> bool:
	if not intrudes(purpose) or state.galaxy == null:
		return false
	var record: WorldRecord = state.galaxy.get_world(world_id)
	var faction: StringName = &"" if record == null else record.controller
	if faction.is_empty() or not has_trait(state, faction, FactionDef.Trait.TERRITORIAL):
		return false
	if FactionRules.attitude(state, faction) >= FactionRules.Attitude.FRIENDLY:
		return false
	return FactionRules.change(state, faction, -1, TRESPASS_CAUSE) != 0


## True when a trip with [param purpose] intrudes on a Territorial faction: a Survey (today's
## Military purpose, renamed in M12-02) or a Salvage.
static func intrudes(purpose: int) -> bool:
	return purpose in [ExpeditionState.Purpose.MILITARY, ExpeditionState.Purpose.SALVAGE]
