## Tests the infection's looks (DroneBlightLook, DroneBlightMesh): each biome and the marsh has
## its own, every look builds, a patch is the same every time, stands on dry ground and shows.
## Bible: docs/content/location-record.md section 4 (photo cues)
extends GdUnitTestSuite

const _LOOKS: Array[StringName] = [&"forest", &"steppe", &"desert", &"ice", &"marsh"]


func _sick(biome: WorldDef.Biome, id: StringName = &"blight_a") -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = id
	facts.biome = biome
	facts.atmosphere = WorldDef.Atmosphere.BREATHABLE
	facts.life = WorldDef.Life.PLANTS
	facts.biohazard = WorldDef.Biohazard.HIGH
	return facts


func _patch(look: StringName) -> DronePropSpec:
	var prop := DronePropSpec.create(&"blight", Vector3(3, 0, 5), Vector3(3, 1.4, 3), Color.RED)
	return prop.with_model(look)


func _patches(spec: DroneSetSpec) -> Array[DronePropSpec]:
	var found: Array[DronePropSpec] = []
	for prop: DronePropSpec in spec.props:
		if prop.kind == &"blight":
			found.append(prop)
	return found


func test_each_biome_wears_its_look() -> void:
	for biome: WorldDef.Biome in DroneBlightLook.NAMES:
		for patch: DronePropSpec in _patches(DroneSetBuilder.build(_sick(biome))):
			assert_str(patch.model).is_equal(DroneBlightLook.NAMES[biome])


func test_a_marsh_has_its_own() -> void:
	var facts: WorldFacts = _sick(WorldDef.Biome.FOREST)
	facts.terrain = WorldDef.Terrain.MARSH
	assert_str(DroneBlightLook.name_for(facts)).is_equal("marsh")


func test_no_two_looks_share_a_shape_or_a_vein() -> void:
	var shapes: Array[int] = []
	var veins: Array[Color] = []
	for name: StringName in _LOOKS:
		var look: DroneBlightLook = DroneBlightLook.of(name)
		assert_array(shapes).not_contains([look.shape])
		assert_array(veins).not_contains([look.vein])
		shapes.append(look.shape)
		veins.append(look.vein)


func test_a_patch_is_the_same_every_time() -> void:
	for name: StringName in _LOOKS:
		var first: Node3D = auto_free(DroneBlightMesh.build(_patch(name)))
		var second: Node3D = auto_free(DroneBlightMesh.build(_patch(name)))
		var one: MeshInstance3D = first.get_child(0)
		var two: MeshInstance3D = second.get_child(0)
		assert_bool(one.mesh.surface_get_arrays(0) == two.mesh.surface_get_arrays(0)).is_true()


func test_every_growth_is_solid() -> void:
	for name: StringName in _LOOKS:
		var node: Node3D = auto_free(DroneBlightMesh.build(_patch(name)))
		var growths: MeshInstance3D = node.get_child(0)
		var box: AABB = growths.mesh.get_aabb()
		assert_bool(box.is_finite()).is_true()
		assert_float(box.size.y).is_between(0.6, 4.0)


func test_the_ground_wears_the_look_under_the_growths() -> void:
	var facts: WorldFacts = _sick(WorldDef.Biome.ICE)
	var ground: ShaderMaterial = DroneGroundMesh.material_of(DroneSetBuilder.build(facts))
	var vein: Color = ground.get_shader_parameter(&"vein_colour")
	assert_bool(vein.is_equal_approx(DroneBlightLook.of(&"ice").vein)).is_true()


func test_patches_stay_out_of_ponds() -> void:
	for index: int in 8:
		var facts: WorldFacts = _sick(WorldDef.Biome.STEPPE, StringName("blight_pond_%d" % index))
		facts.water = WorldDef.Water.STANDING
		var spec: DroneSetSpec = DroneSetBuilder.build(facts)
		var wet: int = 0
		for patch: DronePropSpec in _patches(spec):
			for pond: Vector4 in spec.ponds:
				var at := Vector2(patch.position.x - pond.x, patch.position.z - pond.z)
				wet += 1 if at.length() < pond.w else 0
		assert_int(wet).is_equal(0)
