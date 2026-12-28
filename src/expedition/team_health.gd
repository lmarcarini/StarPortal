class_name TeamHealth
extends RefCounted
## What the base knows of the people away (owner, 2026-12-28). Without the Health tracker (S24) it
## knows who was hurt when it last heard from the team, and reads how the days went once they are
## home; with it, the condition of each member shows all the time, the portal open or not, and so
## does a team that is cut off. Pure.
## Bible: docs/content/m3-beyond-the-ring.md section 4 (Trouble during the day)


## The people of [param plan]'s team alive and on the roster, in team order: the first leads.
static func living(state: GameState, plan: ExpeditionState) -> Array[PersonState]:
	var found: Array[PersonState] = []
	for person_id: StringName in plan.member_ids():
		var person: PersonState = state.staff.find_person(person_id)
		if person != null and person.injury != PersonState.Injury.DEAD:
			found.append(person)
	return found


## True when the base sees the condition of a team away.
static func tracks(state: GameState) -> bool:
	return ResearchPerks.has(state, ResearchPerks.HEALTH_TRACKER)


## True when the base knows that [param person] is injured.
static func shows_injury(state: GameState, person: PersonState) -> bool:
	if person == null or not person.is_injured():
		return false
	for plan: ExpeditionState in state.expeditions.teams():
		if person.id in plan.member_ids():
			return tracks(state) or person.id in plan.heard_hurt
	return true


## The people of [param plan]'s team injured now (or dead), by person id.
static func hurt(state: GameState, plan: ExpeditionState) -> Array[StringName]:
	var found: Array[StringName] = []
	for person_id: StringName in plan.member_ids():
		var person: PersonState = state.staff.find_person(person_id)
		if person != null and person.is_injured():
			found.append(person_id)
	return found


## True when the tracker shows [param plan]'s team cut off before its check-in is missed.
static func in_trouble(state: GameState, plan: ExpeditionState) -> bool:
	if not tracks(state) or plan.mode != ExpeditionState.Mode.AWAY or plan.coming_home:
		return false
	var held: bool = plan.trouble != null and plan.trouble.setback == FieldEventDef.Setback.MISSED
	return held or plan.today == ExpeditionState.DAY_MISSED


## True while the base has not heard yet what [param entry] of the Log says: a field event of a
## team still away.
static func is_untold(state: GameState, entry: LogEntry) -> bool:
	if entry.kind != &"expedition" or str(entry.args.get("reason", "")) != "field_event":
		return false
	var team: ExpeditionState = state.expeditions.at_world(entry.world_id)
	return team != null and entry.tick >= team.departed_tick
