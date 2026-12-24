class_name TripFinds
extends RefCounted
## Everything a team brings home, read as the difference its return makes to the state: before()
## is taken as the team walks in, since() after ExpeditionReturns and the specimens. So nothing a
## return hands out can be left off the team report, whichever rule handed it out. The list is
## kept on the trip's page (TripPage.brought), most important first. A find is {"kind", "id"},
## and "n" for specimens: an address (its key), a paper (document id), an object carried home
## (target id), a lead (target id, an object seen that can be fetched), lore (entry id) or
## specimens (their kind). Pure: changes nothing.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

const ADDRESS: String = "address"
const PAPER: String = "paper"
const OBJECT: String = "object"
const LEAD: String = "lead"
const LORE: String = "lore"
const SPECIMENS: String = "specimens"
## The finds the leader calls about (FindCall), the one to open with first.
const IMPORTANT: Array[String] = [OBJECT, PAPER, ADDRESS]


## What the base had before a team walked in.
class Before:
	extends RefCounted
	## Address keys in the Address Book.
	var addresses: Dictionary[String, bool] = {}
	## Documents received.
	var papers: Array[StringName] = []
	## State of each of the world's targets, by id.
	var targets: Dictionary[StringName, int] = {}
	## Lore entries known of the world.
	var lore: Array[StringName] = []
	## The next specimen's uid.
	var specimen_uid: int = 0


## What the base of [param state] has now, for a team coming home from [param world_id].
static func before(state: GameState, world_id: StringName) -> Before:
	var was := Before.new()
	for entry: AddressEntry in state.address_book.entries:
		was.addresses[entry.address_key] = true
	was.papers.assign(state.archive.received)
	for target: WorldTarget in _targets(state, world_id):
		was.targets[target.id] = state.worlds.targets.state_of(world_id, target.id)
	was.lore = _lore_ids(state, world_id)
	was.specimen_uid = state.artefacts.next_specimen_uid
	return was


## What [param state] gained since [param was], for the team home from [param world_id].
static func since(state: GameState, world_id: StringName, was: Before) -> Array[Dictionary]:
	var leads: Array[Dictionary] = []
	var finds: Array[Dictionary] = []
	for target: WorldTarget in _targets(state, world_id):
		var now: int = state.worlds.targets.state_of(world_id, target.id)
		if now <= was.targets.get(target.id, TargetStates.State.NONE):
			continue
		if now == TargetStates.State.RECOVERED:
			finds.append(find(OBJECT, target.id))
		else:
			leads.append(find(LEAD, target.id))
	for paper: StringName in state.archive.received:
		if not paper in was.papers:
			finds.append(find(PAPER, paper))
	for entry: AddressEntry in state.address_book.entries:
		if not was.addresses.has(entry.address_key):
			finds.append(find(ADDRESS, StringName(entry.address_key)))
	finds.append_array(leads)
	for lore_id: StringName in _lore_ids(state, world_id):
		if not lore_id in was.lore:
			finds.append(find(LORE, lore_id))
	finds.append_array(_specimens(state, was.specimen_uid))
	return finds


## One find of [param kind] and [param id].
static func find(kind: String, id: StringName) -> Dictionary:
	return {"kind": kind, "id": String(id)}


## The finds of [param brought] worth a call, in their order.
static func important(brought: Array[Dictionary]) -> Array[Dictionary]:
	return brought.filter(func(each: Dictionary) -> bool: return each["kind"] in IMPORTANT)


## The finds of [param brought] of [param kind].
static func of_kind(brought: Array[Dictionary], kind: String) -> Array[Dictionary]:
	return brought.filter(func(each: Dictionary) -> bool: return each["kind"] == kind)


static func _targets(state: GameState, world_id: StringName) -> Array[WorldTarget]:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	return [] if facts == null else facts.targets


static func _lore_ids(state: GameState, world_id: StringName) -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: WorldLoreDef in LoreRules.known(state, world_id):
		ids.append(entry.id)
	return ids


static func _specimens(state: GameState, first_uid: int) -> Array[Dictionary]:
	var counts: Dictionary[StringName, int] = {}
	for record: SpecimenRecord in state.artefacts.specimens:
		if record.uid >= first_uid:
			counts[record.kind] = counts.get(record.kind, 0) + 1
	var finds: Array[Dictionary] = []
	for kind: StringName in counts:
		var each: Dictionary = find(SPECIMENS, kind)
		each["n"] = counts[kind]
		finds.append(each)
	return finds
