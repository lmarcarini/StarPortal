class_name FixedArtefacts
extends RefCounted
## The artefacts that are part of the base (ArtefactDef.fixed): our Ring, the first one. They are
## not in ArtefactsState, so nothing can move, steal or trade them; a list shows each as a
## record that stands in the Gate Room, with a uid no held artefact has.
## Bible: docs/content/m4-core-systems.md section 5 (The artefacts screen)

const _FIRST_UID: int = -10


## True when [param state] knows such an artefact.
static func any(state: GameState) -> bool:
	for def: ArtefactDef in state.artefact_defs.values():
		if def.fixed:
			return true
	return false


## True when [param uid] is the uid of one.
static func is_fixed(uid: int) -> bool:
	return uid <= _FIRST_UID


## A record for each, in def order.
static func records(state: GameState) -> Array[ArtefactRecord]:
	var found: Array[ArtefactRecord] = []
	for def: ArtefactDef in state.artefact_defs.values():
		if def.fixed:
			var record := ArtefactRecord.new()
			record.uid = _FIRST_UID - found.size()
			record.artefact = def.id
			found.append(record)
	return found
