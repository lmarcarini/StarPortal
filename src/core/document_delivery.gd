class_name DocumentDelivery
extends RefCounted
## Delivers documents to the Archive when the story says so. A document with
## Arrival.ON_FIRST_LOCK arrives with the first photo of its world: when the Drone's flight
## takes the world's horizon record (DroneFlightEffects, M11-04; the pole camera took it before).
## The record is taken once per world (WorldsState.horizon_records), and a document the Archive
## already holds is skipped, so nothing is ever delivered twice. ON_FIRST_BLOCKED arrives with the
## first Blocked dial at its world (GateSystem), and ON_FIRST_DIG with the first level the player
## digs (ConstructionSystem). AT_START documents are
## delivered once by GameSetup.build_new(). Each delivery posts document_received (through
## DeliverDocumentCommand.deliver). Call only from Command.apply(), SimSystem.tick() or game
## setup.
## Bible: technical-architecture.md#narrative-and-event-scripting,
## gate-and-address-spec.md#where-addresses-come-from, location-record.md section 4 (Step 2)

## Reason of the notice a first-photo delivery posts (the game never pauses for it).
const NOTICE_REASON: StringName = &"document_received"


## Delivers every AT_START document of [param documents] that the Archive does not hold, in
## id order, at the clock's tick. Posts document_received for each and no notice: the player
## starts with them.
static func deliver_start_documents(state: GameState, documents: Array[DocumentDef]) -> void:
	for def: DocumentDef in _sorted(documents):
		if def.arrival == DocumentDef.Arrival.AT_START and not state.archive.has_document(def.id):
			DeliverDocumentCommand.deliver(state, def.id)


## Delivers the ON_FIRST_LOCK documents of [param documents] for [param world_id] that the
## Archive does not hold, in id order, and posts one notice_posted(&"document_received") when
## any arrived; returns true when any did.
static func deliver_first_photo_documents(
	state: GameState, world_id: StringName, documents: Array[DocumentDef]
) -> bool:
	return _deliver_arrivals(state, world_id, documents, DocumentDef.Arrival.ON_FIRST_LOCK)


## Like [method deliver_first_photo_documents], for the ON_FIRST_BLOCKED documents of
## [param world_id], after a Blocked dial there.
static func deliver_blocked_documents(
	state: GameState, world_id: StringName, documents: Array[DocumentDef]
) -> bool:
	return _deliver_arrivals(state, world_id, documents, DocumentDef.Arrival.ON_FIRST_BLOCKED)


## Like [method deliver_first_photo_documents], for the ON_FIRST_DIG documents (which name no
## arrival world), after a new level of the base is dug.
static func deliver_dig_documents(state: GameState, documents: Array[DocumentDef]) -> bool:
	return _deliver_arrivals(state, &"", documents, DocumentDef.Arrival.ON_FIRST_DIG)


static func _deliver_arrivals(
	state: GameState,
	world_id: StringName,
	documents: Array[DocumentDef],
	arrival: DocumentDef.Arrival
) -> bool:
	var delivered: bool = false
	for def: DocumentDef in _sorted(documents):
		if def.arrival != arrival or def.arrival_world_id != world_id:
			continue
		if state.archive.has_document(def.id):
			continue
		DeliverDocumentCommand.deliver(state, def.id)
		delivered = true
	if delivered:
		state.events.post(&"notice_posted", [NOTICE_REASON])
	return delivered


static func _sorted(documents: Array[DocumentDef]) -> Array[DocumentDef]:
	var sorted: Array[DocumentDef] = documents.duplicate()
	sorted.sort_custom(
		func(a: DocumentDef, b: DocumentDef) -> bool: return String(a.id) < String(b.id)
	)
	return sorted
