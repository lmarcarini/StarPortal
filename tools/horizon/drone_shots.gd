extends SceneTree
## Renders the Drone's photo of one procedural world per terrain (and a few more) to PNGs, to
## compare the horizon before and after a change. Run under xvfb-run with
## --rendering-driver opengl3, after `--`: `--out=/abs/folder`.

const TERRAINS: Array[String] = ["FLAT", "BROKEN", "MOUNTAINOUS", "MARSH", "ICE", "DUNES"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = "/tmp/drone_shots"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var found: Dictionary = {}
	var index: int = 0
	while found.size() < TERRAINS.size() * 2 and index < 4000:
		var id: StringName = StringName("pw_%d" % index)
		index += 1
		var facts: WorldFacts = WorldFactRules.derive(id, false)
		var key: String = (
			"%s_%d"
			% [TERRAINS[facts.terrain], 0 if not found.has("%s_0" % TERRAINS[facts.terrain]) else 1]
		)
		if found.has(key):
			continue
		found[key] = facts
	_add_landmark_cases(found)
	for key: String in found:
		var camera := DroneCamera.new()
		root.add_child(camera)
		var facts: WorldFacts = found[key]
		var image: Image = await camera.capture(DroneSetBuilder.build(facts), key)
		camera.queue_free()
		if image != null:
			image.save_png("%s/%s.png" % [out, key])
			print("shot ", key, " ", facts.world_id)
	quit()


## Worlds forced to show each far landmark: a hot mountain world, a dense forest, a strong
## anomaly.
func _add_landmark_cases(found: Dictionary) -> void:
	var volcano: WorldFacts = WorldFactRules.derive(&"lm_volcano", false)
	volcano.terrain = WorldDef.Terrain.BROKEN
	volcano.temperature_hottest_c = 80
	volcano.structures = WorldDef.Structures.NONE
	volcano.anomaly = WorldDef.Anomaly.NONE
	found["LM_VOLCANO"] = volcano
	var tree: WorldFacts = WorldFactRules.derive(&"lm_tree", false)
	tree.terrain = WorldDef.Terrain.FLAT
	tree.biome = WorldDef.Biome.FOREST
	tree.plants = WorldDef.Plants.DENSE
	tree.climate = WorldDef.Climate.TEMPERATE
	tree.structures = WorldDef.Structures.NONE
	tree.anomaly = WorldDef.Anomaly.NONE
	tree.temperature_hottest_c = 25
	found["LM_TREE"] = tree
	var ring: WorldFacts = WorldFactRules.derive(&"lm_ring", false)
	ring.terrain = WorldDef.Terrain.DUNES
	ring.anomaly = WorldDef.Anomaly.STRONG
	found["LM_RING"] = ring
	var tower: WorldFacts = WorldFactRules.derive(&"lm_tower", false)
	tower.terrain = WorldDef.Terrain.BROKEN
	tower.structures = WorldDef.Structures.RUINS
	tower.anomaly = WorldDef.Anomaly.NONE
	found["LM_TOWER"] = tower
