## Acceptance check of M13-10: every authored Act 1 location is reachable from SILL or an entry
## point (the caller's WAYSTATION) along out-links, and its depth is the doc's
## (docs/content/act1-locations.md section 4, the table of locations and the caller's graph).
## Also the mermaid export and the debug page.
## Bible: docs/content/act1-locations.md sections 4 and 7
extends GdUnitTestSuite

## The doc's depth of every authored world (id without "world_").
const DEPTHS: Dictionary[StringName, int] = {
	&"sill": 0,
	&"lintel": 1,
	&"milestone": 2,
	&"quarry": 1,
	&"furrow": 2,
	&"cistern": 2,
	&"hollow": 3,
	&"weir": 2,
	&"ashfall": 2,
	&"orchard": 3,
	&"stillwater": 3,
	&"mire": 3,
	&"glassfield": 3,
	&"bellworks": 3,
	&"lantern": 4,
	&"shrine": 4,
	&"caravan": 4,
	&"spire": 4,
	&"echo": 4,
	&"harbour": 5,
	&"vigil": 5,
	&"brink": 5,
	&"crown": 5,
	&"hearth": 6,
	&"cenotaph": 6,
	&"threshold": 6,
	&"tollgate": 7,
	&"waystation": 0,
	&"ford": 1,
	&"kiln": 1,
	&"market": 2,
	&"sheaf": 3,
	&"barrow": 0,
}

var _worlds: Array[WorldDef] = []


func before_test() -> void:
	_worlds.clear()
	for def: DefBase in Registry.get_all_of(WorldDef):
		_worlds.append(def as WorldDef)
	_worlds = ActGraph.act_worlds(_worlds)


func test_every_world_is_in_the_doc_table() -> void:
	var ids: Array[StringName] = []
	for def: WorldDef in _worlds:
		ids.append(StringName(String(def.id).trim_prefix("world_")))
	ids.sort()
	var expected: Array[StringName] = DEPTHS.keys()
	expected.sort()
	assert_array(ids).is_equal(expected)


func test_every_world_is_reachable() -> void:
	assert_array(ActGraph.unreachable(_worlds)).is_empty()


func test_depths_match_the_doc() -> void:
	var found: Dictionary[StringName, int] = ActGraph.depths(_worlds)
	for id: StringName in DEPTHS:
		var world_id := StringName("world_%s" % id)
		assert_int(found.get(world_id, -1)).override_failure_message(String(id)).is_equal(
			DEPTHS[id]
		)


## The papers of a puzzle arrive with the first lock PUZZLE_LINKS names, and lead where it says.
func test_puzzle_links_match_the_documents() -> void:
	var found: Dictionary[StringName, StringName] = {}
	for each: DefBase in Registry.get_all_of(DocumentDef):
		var def := each as DocumentDef
		if def.arrival == DocumentDef.Arrival.ON_FIRST_LOCK and not def.answer_glyphs.is_empty():
			found[def.arrival_world_id] = def.world_id
	assert_dict(found).is_equal(ActGraph.PUZZLE_LINKS)


func test_an_island_is_unreachable() -> void:
	var island := WorldDef.new()
	island.id = &"world_island"
	var worlds: Array[WorldDef] = _worlds.duplicate()
	worlds.append(island)
	assert_array(ActGraph.unreachable(worlds)).is_equal([&"world_island"])


func test_mermaid_lists_the_doc_edges() -> void:
	var text: String = ActGraph.mermaid(_worlds)
	assert_str(text).starts_with("flowchart TB\n")
	assert_str(text).contains("  SILL --> QUARRY\n")
	assert_str(text).contains("  SILL -. papers .-> LINTEL\n")
	assert_str(text).contains("  LINTEL -. papers .-> MILESTONE\n")
	assert_str(text).contains("  MILESTONE -. papers .-> STILLWATER\n")
	assert_str(text).contains("  MARKET --> SHEAF\n")
	assert_str(text).contains("-.-> HEARTH")
	assert_str(text).contains("-.-> WAYSTATION")
	assert_str(text).contains("SPINE([The Spine's seven discs]) -.-> BARROW")
	assert_str(text).contains("WRITING([The old writing]) -.-> BARROW")


func test_conditions_and_kits() -> void:
	var sill: WorldDef = _def(&"world_sill")
	assert_str(ActGraph.conditions_text(sill)).is_equal("cold Harsh, air Harsh")
	assert_array(ActGraph.kits_of(sill)).is_equal(
		[ConditionRules.COLD_WEATHER_GEAR, ConditionRules.REBREATHERS]
	)
	assert_str(ActGraph.conditions_text(_def(&"world_market"))).is_equal("-")


func test_page_lists_every_world_with_the_players_name() -> void:
	var state := WorldsState.new()
	state.names[&"world_sill"] = "Grey Plateau"
	state.statuses[&"world_sill"] = WorldsState.WorldStatus.PROBED
	var page: ActGraphPage = auto_free(ActGraphPage.new())
	page.show_graph(_worlds, state)
	assert_int(page.world_row_count()).is_equal(DEPTHS.size())
	var first: TreeItem = page.tree.get_root().get_first_child().get_first_child()
	assert_str(first.get_text(0)).is_equal("BARROW")
	first = first.get_next()
	assert_str(first.get_text(0)).is_equal("SILL")
	assert_str(first.get_text(1)).is_equal("Grey Plateau")
	assert_str(first.get_text(2)).is_equal("probed")


func _def(id: StringName) -> WorldDef:
	for def: WorldDef in _worlds:
		if def.id == id:
			return def
	return null


func test_overlay_switches_to_the_graph_page() -> void:
	var overlay: DebugOverlay = auto_free(
		(load("res://src/ui/debug/debug_overlay.tscn") as PackedScene).instantiate()
	)
	add_child(overlay)
	overlay.toggle_graph()
	assert_bool(overlay.is_graph_shown()).is_true()
	overlay.toggle_graph()
	assert_bool(overlay.is_graph_shown()).is_false()
