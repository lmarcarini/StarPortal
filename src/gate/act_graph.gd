class_name ActGraph
extends RefCounted
## The authored Act 1 graphs as a development view (docs/content/act1-locations.md section 7):
## the worlds and their out-links, each world's depth (its shortest path from SILL or the
## caller's WAYSTATION along out-links and the paper puzzles), the worlds nothing reaches, the
## conditions and kits of a world, and the graph as mermaid. Pure static
## over world definitions; nothing is saved.
## Bible: docs/content/act1-locations.md sections 4 and 7

## The entry points of the authored graphs: SILL, where CAIRN's first dial leads, and the caller's
## WAYSTATION and BARROW, which the Spine and the old writing both give (section 5). The seven
## traveller's marks (to HEARTH) add no edge: they are a shortcut from a puzzle, not a log.
const ENTRY_POINTS: Array[StringName] = [&"world_sill", &"world_waystation", &"world_barrow"]
## The paper puzzles: the world whose first lock delivers the papers, and the world they lead to.
## No log lists a puzzle's world (owner, 2026-12-24 and 2027-01-01), and it counts as one step
## from the world that delivers its papers.
const PUZZLE_LINKS: Dictionary[StringName, StringName] = {
	&"world_sill": &"world_lintel",
	&"world_lintel": &"world_milestone",
	&"world_milestone": &"world_stillwater",
}
## The world the traveller's marks dial directly.
const MARKS_TARGET: StringName = &"world_hearth"
const _PREFIX: String = "world_"
const _C := KitDef.Condition
const _B := KitDef.Band
const _CONDITION_NAMES: Array[String] = ["cold", "heat", "air", "radiation", "terrain", "biohazard"]
const _BAND_NAMES: Array[String] = ["Normal", "Harsh", "Extreme", "Beyond"]


## The authored worlds of the graphs: every world but the home world, in the order given.
static func act_worlds(worlds: Array[WorldDef]) -> Array[WorldDef]:
	var found: Array[WorldDef] = []
	for def: WorldDef in worlds:
		if not def.is_home:
			found.append(def)
	return found


## The depth of every world [param worlds] reaches from [constant ENTRY_POINTS] along out-links
## and [constant PUZZLE_LINKS] (breadth first, so the shortest path), by world id. A
## world nothing reaches has no entry.
static func depths(worlds: Array[WorldDef]) -> Dictionary[StringName, int]:
	var by_id: Dictionary[StringName, WorldDef] = _by_id(worlds)
	var found: Dictionary[StringName, int] = {}
	var queue: Array[StringName] = []
	for entry: StringName in ENTRY_POINTS:
		if by_id.has(entry):
			found[entry] = 0
			queue.append(entry)
	while not queue.is_empty():
		var current: StringName = queue.pop_front()
		var links: Array[StringName] = by_id[current].out_links.duplicate()
		if PUZZLE_LINKS.has(current):
			links.append(PUZZLE_LINKS[current])
		for link: StringName in links:
			if by_id.has(link) and not found.has(link):
				found[link] = found[current] + 1
				queue.append(link)
	return found


## The ids in [param worlds] that no entry point reaches, in the order given.
static func unreachable(worlds: Array[WorldDef]) -> Array[StringName]:
	var reached: Dictionary[StringName, int] = depths(worlds)
	var found: Array[StringName] = []
	for def: WorldDef in worlds:
		if not reached.has(def.id):
			found.append(def.id)
	return found


## The worlds of [param worlds] sorted by depth, then by id; the unreachable last.
static func sorted_by_depth(worlds: Array[WorldDef]) -> Array[WorldDef]:
	var reached: Dictionary[StringName, int] = depths(worlds)
	var sorted: Array[WorldDef] = worlds.duplicate()
	sorted.sort_custom(
		func(a: WorldDef, b: WorldDef) -> bool:
			var depth_a: int = reached.get(a.id, 999)
			var depth_b: int = reached.get(b.id, 999)
			if depth_a != depth_b:
				return depth_a < depth_b
			return String(a.id) < String(b.id)
	)
	return sorted


## The codename of [param world_id]: "world_sill" is "SILL". Codenames are for development only.
static func codename(world_id: StringName) -> String:
	return String(world_id).trim_prefix(_PREFIX).to_upper()


## The non-Normal conditions of [param def] as "cold Harsh, air Harsh"; "-" when none.
static func conditions_text(def: WorldDef) -> String:
	var parts: Array[String] = []
	var bands: Array[KitDef.Band] = ConditionRules.bands(WorldFacts.from_def(def))
	for condition: int in bands.size():
		if bands[condition] != _B.NORMAL:
			parts.append("%s %s" % [_CONDITION_NAMES[condition], _BAND_NAMES[bands[condition]]])
	return ", ".join(parts) if not parts.is_empty() else "-"


## The kits that cover the conditions of [param def], each once, in condition order (a Beyond
## band has none).
static func kits_of(def: WorldDef) -> Array[StringName]:
	var kits: Array[StringName] = []
	var bands: Array[KitDef.Band] = ConditionRules.bands(WorldFacts.from_def(def))
	for condition: int in bands.size():
		var kit: StringName = ConditionRules.kit_for(
			condition as KitDef.Condition, bands[condition]
		)
		if not kit.is_empty() and not kits.has(kit):
			kits.append(kit)
	return kits


## The graph as a mermaid flowchart, like the one in the design document: one line per world with
## out-links (worlds in depth order), then the puzzle and entry arrows. Deterministic.
static func mermaid(worlds: Array[WorldDef]) -> String:
	var lines: Array[String] = ["flowchart TB"]
	for def: WorldDef in sorted_by_depth(worlds):
		if def.out_links.is_empty():
			continue
		var targets: Array[String] = []
		for link: StringName in def.out_links:
			targets.append(codename(link))
		lines.append("  %s --> %s" % [codename(def.id), " & ".join(targets)])
	for source: StringName in PUZZLE_LINKS:
		lines.append("  %s -. papers .-> %s" % [codename(source), codename(PUZZLE_LINKS[source])])
	lines.append("  MARKS([Seven traveller's marks]) -.-> %s" % codename(MARKS_TARGET))
	lines.append("  CALL([The caller, day 25]) -.-> %s" % codename(ENTRY_POINTS[1]))
	lines.append("  SPINE([The Spine's seven discs]) -.-> %s" % codename(ENTRY_POINTS[2]))
	lines.append("  WRITING([The old writing]) -.-> %s" % codename(ENTRY_POINTS[2]))
	return "\n".join(lines) + "\n"


static func _by_id(worlds: Array[WorldDef]) -> Dictionary[StringName, WorldDef]:
	var found: Dictionary[StringName, WorldDef] = {}
	for def: WorldDef in worlds:
		found[def.id] = def
	return found
