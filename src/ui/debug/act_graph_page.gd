class_name ActGraphPage
extends VBoxContainer
## The "Act graph" page of the debug overlay (docs/content/act1-locations.md section 7): the
## authored Act 1 worlds as a tree by depth. Each row shows the codename, the player's name for
## the world (WorldsState.name_of), its state in the save, its conditions, its kits and its
## out-links; the row is coloured by the state (unknown grey, locked yellow, probed blue,
## visited and surveyed green). Reads only; English only, set in code with auto-translation off,
## like the cheat panel.
## Bible: docs/content/act1-locations.md section 7

const _COLUMNS: Array[String] = ["World", "Name", "State", "Conditions", "Kits", "Out"]
const _COLOURS: Dictionary[WorldsState.WorldStatus, Color] = {
	WorldsState.WorldStatus.UNKNOWN: Color(0.6, 0.6, 0.6),
	WorldsState.WorldStatus.LOCKED: Color(0.95, 0.85, 0.4),
	WorldsState.WorldStatus.PROBED: Color(0.5, 0.75, 1.0),
	WorldsState.WorldStatus.VISITED: Color(0.55, 0.9, 0.55),
	WorldsState.WorldStatus.SURVEYED: Color(0.55, 0.9, 0.55),
	WorldsState.WorldStatus.CONTACTED: Color(0.55, 0.9, 0.55),
}

## The tree of rows, a depth row with its worlds under it.
var tree := Tree.new()


func _init() -> void:
	name = &"ActGraphPage"
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tree.columns = _COLUMNS.size()
	tree.column_titles_visible = true
	tree.hide_root = true
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for column: int in _COLUMNS.size():
		tree.set_column_title(column, _COLUMNS[column])
	add_child(tree)


## Rebuilds the rows from [param worlds] (every authored WorldDef) and the saved [param state].
func show_graph(worlds: Array[WorldDef], state: WorldsState) -> void:
	tree.clear()
	var root: TreeItem = tree.create_item()
	var acts: Array[WorldDef] = ActGraph.act_worlds(worlds)
	var depths: Dictionary[StringName, int] = ActGraph.depths(acts)
	var depth_items: Dictionary[int, TreeItem] = {}
	for def: WorldDef in ActGraph.sorted_by_depth(acts):
		var depth: int = depths.get(def.id, -1)
		if not depth_items.has(depth):
			var heading: TreeItem = tree.create_item(root)
			heading.set_text(0, "Depth %d" % depth if depth >= 0 else "Unreachable")
			depth_items[depth] = heading
		_add_row(depth_items[depth], def, state)


## The number of world rows (not depth headings).
func world_row_count() -> int:
	var count: int = 0
	var root: TreeItem = tree.get_root()
	if root == null:
		return 0
	for heading: TreeItem in root.get_children():
		count += heading.get_child_count()
	return count


func _add_row(parent: TreeItem, def: WorldDef, state: WorldsState) -> void:
	var status: WorldsState.WorldStatus = state.status_of(def.id)
	var kits: Array[String] = []
	for kit: StringName in ActGraph.kits_of(def):
		kits.append(String(kit).trim_prefix("kit_"))
	var links: Array[String] = []
	for link: StringName in def.out_links:
		links.append(ActGraph.codename(link))
	var cells: Array[String] = [
		ActGraph.codename(def.id),
		state.name_of(def.id) if not state.name_of(def.id).is_empty() else "-",
		WorldsState.STATUS_NAMES[status],
		ActGraph.conditions_text(def),
		", ".join(kits) if not kits.is_empty() else "-",
		", ".join(links) if not links.is_empty() else "-",
	]
	var item: TreeItem = tree.create_item(parent)
	for column: int in cells.size():
		item.set_text(column, cells[column])
		item.set_custom_color(column, _COLOURS[status])
