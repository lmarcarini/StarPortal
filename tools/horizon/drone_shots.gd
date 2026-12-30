extends SceneTree
## Renders the Drone's photo of one procedural world per terrain (and a few more) to PNGs, to
## compare the horizon before and after a change. Run under xvfb-run with
## --rendering-driver opengl3, after `--`: `--out=/abs/folder`, `--at=0.25` for another moment of
## the sweep than the photo's (DroneSweepRules), `--only=W_` for the names that
## begin so, `--part=0/3` to draw every third world (run the parts side by side).

const TERRAINS: Array[String] = ["FLAT", "BROKEN", "MOUNTAINOUS", "MARSH", "ICE", "DUNES"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = "/tmp/drone_shots"
	var moment: float = DroneSweepRules.PHOTO_AT
	var only: String = ""
	var part: PackedStringArray = ["0", "1"]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
		elif arg.begins_with("--at="):
			moment = arg.substr(5).to_float()
		elif arg.begins_with("--only="):
			only = arg.substr(7)
		elif arg.begins_with("--part="):
			part = arg.substr(7).split("/")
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
	_add_land_cases(found)
	var keys: Array = found.keys().filter(func(key: String) -> bool: return key.begins_with(only))
	for place: int in range(part[0].to_int(), keys.size(), part[1].to_int()):
		var key: String = keys[place]
		var camera := DroneCamera.new()
		root.add_child(camera)
		var facts: WorldFacts = found[key]
		var spec: DroneSetSpec = DroneSetBuilder.for_scene(facts.scene())
		if moment != DroneSweepRules.PHOTO_AT:
			var pose: Transform3D = DroneSweepRules.pose_at(spec, moment).transform()
			spec.camera_position = pose.origin
			spec.camera_target = pose.origin - pose.basis.z * 10.0
		var image: Image = await camera.capture(spec, key)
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


## Worlds forced to show each kind of water and path.
func _add_land_cases(found: Dictionary) -> void:
	var waters: Dictionary[String, int] = {
		"W_SEA": WorldDef.Water.SEA, "W_LAKE": WorldDef.Water.LAKE, "W_RIVER": WorldDef.Water.RIVERS
	}
	for key: String in waters:
		for terrain: int in [WorldDef.Terrain.FLAT, WorldDef.Terrain.BROKEN]:
			var facts: WorldFacts = _plain(StringName("%s_%d" % [key, terrain]))
			facts.terrain = terrain as WorldDef.Terrain
			facts.water = waters[key] as WorldDef.Water
			found["%s_%d" % [key, terrain]] = facts
	var road: WorldFacts = _plain(&"p_road")
	road.structures = WorldDef.Structures.RUINS
	found["P_ROAD"] = road
	var track: WorldFacts = _plain(&"p_track")
	track.is_guarded = true
	found["P_TRACK"] = track
	var bed: WorldFacts = _plain(&"p_bed_dry")
	bed.climate = WorldDef.Climate.ARID
	bed.biome = WorldDef.Biome.DESERT
	bed.animals = WorldDef.Animals.NONE
	found["P_BED"] = bed


func _plain(id: StringName) -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = id
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.sky = WorldDef.SkyColour.BLUE
	facts.sun = WorldDef.Sun.YELLOW
	facts.climate = WorldDef.Climate.TEMPERATE
	facts.biome = WorldDef.Biome.STEPPE
	facts.terrain = WorldDef.Terrain.FLAT
	facts.plants = WorldDef.Plants.SPARSE
	facts.animals = WorldDef.Animals.PRESENT
	facts.structures = WorldDef.Structures.NONE
	return facts
