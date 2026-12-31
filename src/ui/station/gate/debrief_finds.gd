class_name DebriefFinds
extends RefCounted
## The words for each thing a team brought home (TripFinds): what it is, and where it is now, so
## the team report never says only "New address" (owner, 2026-12-24). Also the list the leader
## reads out in the call (FindCall) and the note under a Salvage trip that only searched. Reads
## the state; pure, translated with the TranslationServer so it stays static.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

## The icon of each kind of find (RefIcons ids).
const ICONS: Dictionary[String, StringName] = {
	TripFinds.ADDRESS: &"gate",
	TripFinds.PAPER: &"office",
	TripFinds.OBJECT: &"crate",
	TripFinds.LEAD: &"eye",
	TripFinds.LORE: &"list",
	TripFinds.SPECIMENS: &"specimen",
}
## Finding icon ids a find on the page says better.
const COVERED: Array[StringName] = [&"eye", &"list", &"canister"]
## The token of a call's text that the list of important finds replaces.
const TOKEN: String = "{finds}"


## The icon of [param find].
static func icon(find: Dictionary) -> StringName:
	return ICONS.get(find["kind"], &"eye")


## What [param find] of the trip to [param world_id] is: "New address K7·3A".
static func title(find: Dictionary, world_id: StringName, state: GameState) -> String:
	var id := StringName(str(find["id"]))
	match find["kind"]:
		TripFinds.ADDRESS:
			return _tr(&"DEBRIEF_FIND_ADDRESS").format({"code": AddressCode.of_key(String(id))})
		TripFinds.PAPER:
			return DocumentText.title(_document(id, state))
		TripFinds.OBJECT, TripFinds.LEAD:
			var target: WorldTarget = _target(world_id, id, state)
			if target == null or target.name_key.is_empty():
				return String(id)
			var name: String = _tr(target.name_key)
			return name.left(1).to_upper() + name.substr(1)
		TripFinds.LORE:
			for entry: WorldLoreDef in LoreRules.known(state, world_id):
				if entry.id == id:
					return LocationName.fill(_tr(entry.text_key), state)
		TripFinds.SPECIMENS:
			var count: int = type_convert(find["n"], TYPE_INT)
			var kind: String = _tr(StringName("SPECIMEN_KIND_" + String(id).to_upper()))
			return "%s: %s" % [DebriefText.specimens(count), kind]
	return String(id)


## [param find] in a few words, for the report's short screen: as title(), but a lead says it was
## only seen and a piece of the world's story is not told out.
static func short_title(find: Dictionary, world_id: StringName, state: GameState) -> String:
	if find["kind"] == TripFinds.LORE:
		return _tr(&"DEBRIEF_FIND_LORE")
	var name: String = title(find, world_id, state)
	if find["kind"] == TripFinds.LEAD:
		return _tr(&"DEBRIEF_FIND_LEAD").format({"name": name})
	return name


## Where [param find] is and what to do with it: "In Destinations at the Gate. Never dialed."
static func place(find: Dictionary, world_id: StringName, state: GameState) -> String:
	var id := StringName(str(find["id"]))
	match find["kind"]:
		TripFinds.ADDRESS:
			var entry: AddressEntry = state.address_book.find(String(id))
			var fresh: bool = entry != null and entry.last_dialed_tick < 0
			return _tr(&"DEBRIEF_PLACE_ADDRESS_NEW" if fresh else &"DEBRIEF_PLACE_ADDRESS")
		TripFinds.PAPER:
			return _tr(&"DEBRIEF_PLACE_PAPER")
		TripFinds.OBJECT:
			var kept: bool = is_in_holding(find, world_id, state)
			return _tr(&"DEBRIEF_PLACE_HOLDING" if kept else &"DEBRIEF_PLACE_OBJECT_FOLDER")
		TripFinds.LEAD:
			var open: bool = state.worlds.targets.is_recoverable(world_id, id)
			return _tr(&"DEBRIEF_PLACE_LEAD" if open else &"DEBRIEF_PLACE_FOLDER")
		TripFinds.SPECIMENS:
			return _tr(&"DEBRIEF_PLACE_HOLDING")
	return _tr(&"DEBRIEF_PLACE_FOLDER")


## True when [param find] is kept in Holding: specimens, and objects that are an artefact. Any
## other object is only written up in its location's folder.
static func is_in_holding(find: Dictionary, world_id: StringName, state: GameState) -> bool:
	if find["kind"] == TripFinds.SPECIMENS:
		return true
	if find["kind"] != TripFinds.OBJECT:
		return false
	var target: WorldTarget = _target(world_id, StringName(str(find["id"])), state)
	return target != null and not target.artefact_id.is_empty()


## Why a Salvage trip that did its work on [param page] carried nothing home; "" for any other.
static func salvage_note(page: TripPage, state: GameState) -> String:
	if page == null or page.purpose != ExpeditionState.Purpose.SALVAGE:
		return ""
	if (
		page.outcome != "success"
		or not TripFinds.of_kind(page.brought, TripFinds.OBJECT).is_empty()
	):
		return ""
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, page.world_id)
	if facts != null:
		for target: WorldTarget in facts.targets:
			if state.worlds.targets.is_recoverable(page.world_id, target.id):
				return _tr(&"DEBRIEF_SALVAGE_SEARCHED")
	return _tr(&"DEBRIEF_SALVAGE_NONE")


## [param text] of a call about trip [param number] with TOKEN replaced by its important finds:
## "New address K7·3A, New address B2·4C".
static func fill(text: String, number: int, state: GameState) -> String:
	if not text.contains(TOKEN):
		return text
	var page: TripPage = TripPages.numbered(state, number)
	var names: PackedStringArray = []
	if page != null:
		for find: Dictionary in TripFinds.important(page.brought):
			names.append(title(find, page.world_id, state))
	return text.replace(TOKEN, "; ".join(names))


static func _target(world_id: StringName, id: StringName, state: GameState) -> WorldTarget:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	return null if facts == null else facts.find_target(id)


static func _document(id: StringName, state: GameState) -> DocumentDef:
	for def: DocumentDef in state.document_defs:
		if def.id == id:
			return def
	return null


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
