class_name NameIdeas
extends RefCounted
## Ready-made names the SUGGEST key offers for a location: by its biome once that is on file,
## else from a general list. Names already given are skipped. Pure static: the same world always
## gets the same order.
## Bible: docs/content/location-record.md section 1 (the player names a location)

## Names in each list.
const PER_LIST: int = 6
## The general list, for a location whose biome is not on file.
const ANY: String = "ANY"
## The lists' keys, indexed as RecordFolderText.BIOME_KEYS.
const BIOMES: Array[String] = ["BARREN", "ICE", "DESERT", "STEPPE", "FOREST"]


## The [param press]-th idea (from 0) for [param world_id]; with every idea taken, the first one
## followed by the address code.
static func idea(state: GameState, world_id: StringName, press: int) -> String:
	var free: PackedStringArray = _free(state, world_id)
	var first: int = absi(String(world_id).hash())
	if free.is_empty():
		var code: String = AddressCode.of_world(world_id, state)
		return "%s %s" % [_name(_list(state, world_id), first % PER_LIST), code]
	return free[(first + press) % free.size()]


static func _free(state: GameState, world_id: StringName) -> PackedStringArray:
	var taken: Array[String] = state.worlds.names.values()
	var free: PackedStringArray = []
	for index: int in PER_LIST:
		var text: String = _name(_list(state, world_id), index)
		if not taken.has(text):
			free.append(text)
	return free


static func _list(state: GameState, world_id: StringName) -> String:
	var biome: String = RecordFolderText.biome(state, world_id)
	for index: int in BIOMES.size():
		if biome == String(TranslationServer.translate(RecordFolderText.BIOME_KEYS[index])):
			return BIOMES[index]
	return ANY


static func _name(list: String, index: int) -> String:
	return String(TranslationServer.translate("NAME_IDEA_%s_%d" % [list, index + 1]))
