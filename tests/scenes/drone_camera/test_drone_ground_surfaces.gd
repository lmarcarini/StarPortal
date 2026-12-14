## Tests for the Drone sets' ground textures (DroneGroundSurfaces): which CC0 texture each kind
## of world wears, that every one loads, and that the ground and rocks wear them.
## Bible: docs/content/act1-locations.md section 6 (way 1, terrain)
extends GdUnitTestSuite


func _facts(biome: int, climate: int, terrain: int) -> WorldFacts:
	var facts := WorldFacts.new()
	facts.world_id = &"ground_test"
	facts.biome = biome
	facts.climate = climate
	facts.terrain = terrain
	return facts


## Frozen is snow, dunes and desert sand, marsh mud, forest and steppe grass, barren flat gravel
## and barren rough rock; peaks are snow when frozen, sand on dunes, rock otherwise.
func test_each_world_wears_its_ground() -> void:
	(
		assert_str(
			DroneGroundSurfaces.ground_of(
				_facts(WorldDef.Biome.STEPPE, WorldDef.Climate.FROZEN, WorldDef.Terrain.FLAT)
			)
		)
		. is_equal(DroneGroundSurfaces.SNOW)
	)
	(
		assert_str(
			DroneGroundSurfaces.ground_of(
				_facts(WorldDef.Biome.BARREN, WorldDef.Climate.ARID, WorldDef.Terrain.DUNES)
			)
		)
		. is_equal(DroneGroundSurfaces.SAND)
	)
	(
		assert_str(
			DroneGroundSurfaces.ground_of(
				_facts(WorldDef.Biome.DESERT, WorldDef.Climate.ARID, WorldDef.Terrain.BROKEN)
			)
		)
		. is_equal(DroneGroundSurfaces.SAND)
	)
	(
		assert_str(
			DroneGroundSurfaces.ground_of(
				_facts(WorldDef.Biome.FOREST, WorldDef.Climate.TROPICAL, WorldDef.Terrain.MARSH)
			)
		)
		. is_equal(DroneGroundSurfaces.MUD)
	)
	(
		assert_str(
			DroneGroundSurfaces.ground_of(
				_facts(WorldDef.Biome.FOREST, WorldDef.Climate.TEMPERATE, WorldDef.Terrain.FLAT)
			)
		)
		. is_equal(DroneGroundSurfaces.GRASS)
	)
	(
		assert_str(
			DroneGroundSurfaces.ground_of(
				_facts(WorldDef.Biome.BARREN, WorldDef.Climate.ARID, WorldDef.Terrain.FLAT)
			)
		)
		. is_equal(DroneGroundSurfaces.GRAVEL)
	)
	(
		assert_str(
			DroneGroundSurfaces.ground_of(
				_facts(WorldDef.Biome.BARREN, WorldDef.Climate.ARID, WorldDef.Terrain.MOUNTAINOUS)
			)
		)
		. is_equal(DroneGroundSurfaces.ROCK)
	)
	(
		assert_str(
			DroneGroundSurfaces.top_of(
				_facts(WorldDef.Biome.BARREN, WorldDef.Climate.FROZEN, WorldDef.Terrain.MOUNTAINOUS)
			)
		)
		. is_equal(DroneGroundSurfaces.SNOW)
	)
	(
		assert_str(
			DroneGroundSurfaces.top_of(
				_facts(WorldDef.Biome.DESERT, WorldDef.Climate.ARID, WorldDef.Terrain.DUNES)
			)
		)
		. is_equal(DroneGroundSurfaces.SAND)
	)
	(
		assert_str(
			DroneGroundSurfaces.top_of(
				_facts(WorldDef.Biome.STEPPE, WorldDef.Climate.TEMPERATE, WorldDef.Terrain.BROKEN)
			)
		)
		. is_equal(DroneGroundSurfaces.ROCK)
	)


func test_every_surface_loads() -> void:
	for surface: StringName in [
		DroneGroundSurfaces.GRASS,
		DroneGroundSurfaces.MUD,
		DroneGroundSurfaces.SAND,
		DroneGroundSurfaces.GRAVEL,
		DroneGroundSurfaces.ROCK,
		DroneGroundSurfaces.SNOW
	]:
		assert_object(DroneGroundSurfaces.colour_texture(surface)).is_not_null()
		assert_object(DroneGroundSurfaces.normal_texture(surface)).is_not_null()


## The set's ground wears the spec's surfaces, and a rock wears the rock texture over its colour.
func test_the_ground_and_rocks_wear_them() -> void:
	var facts: WorldFacts = _facts(
		WorldDef.Biome.DESERT, WorldDef.Climate.ARID, WorldDef.Terrain.DUNES
	)
	var spec: DroneSetSpec = DroneSetBuilder.build(facts)
	assert_str(spec.ground_surface).is_equal(DroneGroundSurfaces.SAND)
	var ground: MeshInstance3D = auto_free(DroneGroundMesh.build(spec))
	var material := ground.material_override as ShaderMaterial
	assert_object(material).is_not_null()
	assert_object(material.get_shader_parameter(&"ground_colour")).is_same(
		DroneGroundSurfaces.colour_texture(DroneGroundSurfaces.SAND)
	)
	var rock_colour := Color("#6b5a48")
	var rock: Node3D = auto_free(
		DroneNatureMeshes.build(
			DronePropSpec.create(&"rock", Vector3.ZERO, Vector3.ONE, rock_colour)
		)
	)
	var shape := rock.get_child(0) as MeshInstance3D
	assert_object(shape.material_override).is_same(
		DroneGroundSurfaces.textured(rock_colour, DroneGroundSurfaces.ROCK)
	)
