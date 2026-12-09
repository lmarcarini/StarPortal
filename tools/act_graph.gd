extends SceneTree
## Exports the authored Act 1 graphs to mermaid, so the design document never drifts from the
## data: `godot --headless --path . --script tools/act_graph.gd`. Prints the flowchart, then a
## line "unreachable: ..." for any world no entry point reaches. Exits non-zero when there is one.
## Tool code only: it is not part of the game and `tools/` is not exported.
## Bible: docs/content/act1-locations.md section 7


func _init() -> void:
	var registry: ContentSource.RegistryScript = ContentSource.new_registry()
	var load_errors: Array[String] = registry.load_all().value
	for line: String in load_errors:
		print("PROBLEM: " + line)
	var worlds: Array[WorldDef] = []
	for def: DefBase in registry.get_all_of(WorldDef):
		worlds.append(def as WorldDef)
	worlds = ActGraph.act_worlds(worlds)
	print(ActGraph.mermaid(worlds))
	var lost: Array[StringName] = ActGraph.unreachable(worlds)
	registry.free()
	if lost.is_empty() and load_errors.is_empty():
		quit(0)
		return
	print("unreachable: %s" % ", ".join(lost.map(ActGraph.codename)))
	quit(1)
