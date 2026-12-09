class_name MusterDeparture
extends RefCounted
## Sends a marked team through the Ring once it has gathered (M16-07). Kept apart from
## MusterRules because it needs ExpeditionRules and SendTeamCommand, and MusterRules is also read
## by the Gate hall's scene (a station definition loads it), which must not pull those in: they
## reach scripts that need the Registry autoload and break scripts/validate.sh.
## Bible: docs/content/base-3d.md section 8


## Sends the team marked to leave once everyone is in the Gate Room and the wormhole is open to
## its world (WalkSystem calls this after everyone has moved). A team that can no longer go
## (someone hurt or gone, too little open time, ...) is released.
static func tick_departure(state: GameState) -> void:
	var marked: Mustering = state.expeditions.mustering
	if not marked.is_active():
		return
	var ids: Array[StringName] = marked.pick.ids()
	var error: StringName = ExpeditionRules.team_error(state, marked.pick)
	if error.is_empty() and not MusterRules.gathered(state, ids):
		return
	if error.is_empty() and not _open_to(state, marked.world_id):
		return
	var send: SendTeamCommand = SendTeamCommand.create(marked.pick)
	if error.is_empty():
		error = send.validate(state).error_code
	if error.is_empty():
		marked.clear()
		SendTeamCommand.depart_now(state, send.pick)
		return
	marked.clear()
	MusterRules.release(state, ids)


static func _open_to(state: GameState, world: StringName) -> bool:
	return (
		state.gate.mode == GateState.RingMode.LOCKED
		and not state.gate.is_incoming_lock()
		and state.gate.connected_world_id == world
	)
