class_name RampMuster
extends RefCounted
## Who stands on the Gate hall's ramp (M16-07, docs/content/base-3d.md section 8): the team being
## planned (the mission sheet's draft), else the team marked to leave (ExpeditionsState.mustering),
## else the team of a running mission order, but only those who are in the Gate Room: the rest
## are not drawn until they arrive. Pure: no nodes.
## Bible: docs/content/base-3d.md section 8


## The people of the team the hall is waiting for, leader first: [param sheet_ids] while the
## mission sheet is open on a send, else the mustering team, else the team of a mission order
## still gathering, dialling or sending; empty with none.
static func planned(
	state: GameState, sheet_ids: Array[StringName], sheet_open: bool
) -> Array[StringName]:
	if state == null:
		return []
	if sheet_open:
		return sheet_ids
	if state.expeditions.mustering.is_active():
		return state.expeditions.mustering.pick.ids()
	var order: MissionOrder = state.expeditions.order
	var gathering: Array[MissionOrder.Phase] = [
		MissionOrder.Phase.WAIT_CHARGE, MissionOrder.Phase.DIALLING, MissionOrder.Phase.SENDING
	]
	var none: Array[StringName] = []
	return order.pick.ids() if order.phase in gathering else none


## The people of [param ids] who are in the Gate hall now: on the base, not through the Ring, and
## in the Gate Room (MusterRules.in_hall), in the same order.
static func present(state: GameState, ids: Array[StringName]) -> Array[StringName]:
	var found: Array[StringName] = []
	if state == null:
		return found
	var away: Array[StringName] = state.expeditions.away_ids()
	for person_id: StringName in ids:
		var person: PersonState = state.staff.find_person(person_id)
		if person != null and not person_id in away and MusterRules.in_hall(state, person):
			found.append(person_id)
	return found
