class_name ConsoleLog
extends RefCounted
## What a far Ring lists in its log of recent dials. An authored world's log lists exactly its
## out-links in the Act 1 graph (WorldDef.out_links, 0 to 3), never a procedural world. A
## procedural world's log lists the procedural worlds nearest to it, never CAIRN or an authored
## (story) world. An Archaeological expedition copies it (M9-04, PurposeReturns). Pure static
## over the derived galaxy; nothing is saved.
## Bible: gate-and-address-spec.md#where-addresses-come-from (far Ring logs);
## docs/content/m9-expeditions-first.md section 6

## Fewest worlds a console lists.
const MIN_ENTRIES: int = 2
## Most worlds a console lists.
const MAX_ENTRIES: int = 4

## FNV-1a 64-bit offset basis and prime, for a hash that never changes between runs or engine
## versions (String.hash() may).
const _FNV_OFFSET: int = -3750763034362895579
const _FNV_PRIME: int = 1099511628211


## The worlds a far Ring's console lists. An authored world lists its out-links, in order (ids
## the galaxy does not hold are skipped). A procedural world lists the nearest procedural worlds
## by distance (ties by id), excluding CAIRN and authored worlds; the count (2..4) comes from a
## stable hash of the world id, so it never changes between runs. Empty when the world is unknown.
static func listed_worlds(world_id: StringName, galaxy: GalaxyCatalogue) -> Array[StringName]:
	var origin: WorldRecord = galaxy.get_world(world_id)
	if origin != null and origin.is_authored:
		return _linked_worlds(origin, galaxy)
	return nearest_worlds(world_id, galaxy, entry_count(world_id))


## The addresses (GateAddress.key(), written for CAIRN) of the worlds the log of
## [param world_id] lists, in log order. [param state] must have its galaxy set.
static func listed_keys(state: GameState, world_id: StringName) -> Array[String]:
	var keys: Array[String] = []
	var galaxy: GalaxyCatalogue = state.galaxy
	var home_origin: int = galaxy.home().origin_glyph
	for listed_id: StringName in listed_worlds(world_id, galaxy):
		keys.append(galaxy.address_of(listed_id, home_origin).key())
	return keys


## The [param count] procedural worlds nearest to [param world_id] by distance (ties by id),
## excluding CAIRN and authored worlds: the console's log read deeper (the MOTH Ring scan).
static func nearest_worlds(
	world_id: StringName, galaxy: GalaxyCatalogue, count: int
) -> Array[StringName]:
	var listed: Array[StringName] = []
	var origin: WorldRecord = galaxy.get_world(world_id)
	if origin == null:
		return listed
	var candidates: Array[Array] = []
	for record: WorldRecord in galaxy.all_worlds():
		if record.id == world_id or record.is_home or record.is_authored:
			continue
		var distance: int = AddressRule.squared_distance(record.position_ly, origin.position_ly)
		candidates.append([distance, String(record.id)])
	candidates.sort_custom(_nearer_first)
	for index: int in mini(count, candidates.size()):
		listed.append(StringName(str(candidates[index][1])))
	return listed


## The out-links of the authored [param origin] that the galaxy holds, never CAIRN.
static func _linked_worlds(origin: WorldRecord, galaxy: GalaxyCatalogue) -> Array[StringName]:
	var listed: Array[StringName] = []
	for link: StringName in origin.out_links:
		var record: WorldRecord = galaxy.get_world(link)
		if record != null and not record.is_home:
			listed.append(link)
	return listed


## How many worlds the console of [param world_id] lists, MIN_ENTRIES..MAX_ENTRIES.
static func entry_count(world_id: StringName) -> int:
	var spread: int = MAX_ENTRIES - MIN_ENTRIES + 1
	return MIN_ENTRIES + posmod(stable_hash(String(world_id)), spread)


## FNV-1a 64-bit hash of the UTF-8 bytes of [param text].
static func stable_hash(text: String) -> int:
	var hash_value: int = _FNV_OFFSET
	for byte: int in text.to_utf8_buffer():
		hash_value = (hash_value ^ byte) * _FNV_PRIME
	return hash_value


## Orders [distance squared, id] pairs by distance, then by id.
static func _nearer_first(a: Array, b: Array) -> bool:
	var distance_a: int = a[0]
	var distance_b: int = b[0]
	if distance_a != distance_b:
		return distance_a < distance_b
	return str(a[1]) < str(b[1])
