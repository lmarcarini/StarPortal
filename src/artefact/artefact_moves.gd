class_name ArtefactMoves
extends RefCounted
## Where an artefact can stand and what moving it there takes. Pure: the places are the Gate
## Room's holding and every storage room that stands; a move is one command.
## Bible: docs/content/m4-core-systems.md section 5 (The artefacts screen)


## The places: ArtefactRecord.IN_HOLDING first, then the uids of the storage rooms, in base order.
static func places(state: GameState) -> Array[int]:
	var found: Array[int] = [ArtefactRecord.IN_HOLDING]
	for room: RoomState in state.base.rooms:
		var def: RoomDef = state.room_defs.get(room.def_id)
		if def != null and def.artefact_slots > 0 and PowerRules.is_standing(room):
			found.append(ArtefactRules.room_uid_of(room.id))
	return found


## How many artefacts stand at [param place] (x) of how many it takes (y).
static func filled(state: GameState, place: int) -> Vector2i:
	if place == ArtefactRecord.IN_HOLDING:
		return Vector2i(ArtefactRules.holding(state).size(), ArtefactRules.capacity(state))
	var room: RoomState = state.base.find_room(ModifierRules.room_id_of(place))
	var def: RoomDef = null if room == null else state.room_defs.get(room.def_id)
	return Vector2i(
		ArtefactRules.slots_used(state, place), 0 if def == null else def.artefact_slots
	)


## The command that moves [param record] to [param place].
static func command(record: ArtefactRecord, place: int) -> Command:
	if place != ArtefactRecord.IN_HOLDING:
		return HouseArtefactCommand.new(record.uid, place)
	if record.room_uid == ArtefactRecord.AT_GATE:
		return RetrieveArtefactCommand.new(record.uid)
	return UnhouseArtefactCommand.new(record.uid)
