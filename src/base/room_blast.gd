class_name RoomBlast
extends RefCounted
## Blast upgrades of room doors, pure (M16-03): who may be upgraded, building them over ticks,
## and breaching a sealed one (it goes back to a plain door). Numbers are today's bulkhead's
## (BalanceConfig.door_cost_k and door_build_ticks). The Gate Room's doors cannot be upgraded.
## Bible: docs/content/base-3d.md section 5


## Why [param door] of [param room] cannot be upgraded now: &"gate_room", &"already_blast",
## &"needs_research" or &"insufficient_funds"; &"" when it can.
static func upgrade_error(state: GameState, room: RoomState, door: RoomDoorState) -> StringName:
	if room.def_id == StartingBase.GATE_ROOM_DEF:
		return &"gate_room"
	if door.kind == RoomDoorState.Kind.BLAST:
		return &"already_blast"
	if not ResearchPerks.has(state, ResearchPerks.BLAST_DOOR):
		return &"needs_research"
	return state.budget.spend_error(state.balance.door_cost_k)


## True when [param door] is a BLAST door that has been built.
static func is_built_blast(door: RoomDoorState) -> bool:
	return door.kind == RoomDoorState.Kind.BLAST and door.build_ticks_left == 0


## True when some room door of [param base] is still being upgraded.
static func any_building(base: BaseState) -> bool:
	for room: RoomState in base.rooms:
		for door: RoomDoorState in room.doors:
			if door.build_ticks_left > 0:
				return true
	return false


## Builds every upgrading room door of [param state] by [param step] ticks (they stay open);
## posts room_doors_changed when one finishes.
static func tick_builds(state: GameState, step: int) -> void:
	for room: RoomState in state.base.rooms:
		for door: RoomDoorState in room.doors:
			if door.build_ticks_left == 0:
				continue
			door.build_ticks_left = maxi(door.build_ticks_left - step, 0)
			if door.build_ticks_left == 0:
				state.events.post(&"room_doors_changed", [room.id])


## True when [param door] carries built plating.
static func plated(door: RoomDoorState) -> bool:
	var item: InstallationState = InstallationRules.find(door.installations, SentryRules.PLATING)
	return item != null and item.is_built()


## Works one tick on the sealed room door at [param edge] (Vector4i from
## BasePaths.first_sealed_edge()); at [param needed] ticks (doubled by plating) it is breached:
## back to a plain open door, its plating lost. Posts room_doors_changed.
static func breach_step(state: GameState, edge: Vector4i, needed: int) -> void:
	var room: RoomState = BasePaths.occupancy(state.base, state.room_defs).get(
		Vector3i(edge.x, edge.y, edge.z)
	)
	var door: RoomDoorState = room.find_door(Vector2i(edge.x, edge.y), edge.w) if room else null
	if door == null or not door.blocks():
		return
	if plated(door):
		needed *= 2
	door.breach_ticks += 1
	if door.breach_ticks < needed:
		return
	reset_plain(door)
	state.events.post(&"room_doors_changed", [room.id])


## Turns [param door] back into a plain open door.
static func reset_plain(door: RoomDoorState) -> void:
	door.kind = RoomDoorState.Kind.PLAIN
	door.mode = RoomDoorState.Mode.OPEN
	door.breach_ticks = 0
	door.build_ticks_left = 0
	door.paid_k = 0
	door.installations.clear()
