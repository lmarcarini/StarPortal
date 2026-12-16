## Tests for the Drone sets' kit models (DroneModels): which model a prop wears, that every one
## loads, that a model fits its prop's size and takes its colour, and the ruined walls and the
## thermal camera's houses.
## Bible: docs/content/act1-locations.md section 6 (way 1, props)
extends GdUnitTestSuite


func _prop(kind: StringName, size: Vector3, colour: Color) -> DronePropSpec:
	return DronePropSpec.create(kind, Vector3(3.0, 0.0, -7.0), size, colour)


func _height(node: Node3D) -> float:
	var top: float = -INF
	var bottom: float = INF
	for found: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := found as MeshInstance3D
		var box: AABB = node.transform * mesh_node.transform * mesh_node.get_aabb()
		top = maxf(top, box.end.y)
		bottom = minf(bottom, box.position.y)
	return top - bottom


func test_every_model_loads() -> void:
	var names: Array[StringName] = []
	for family: StringName in [
		DroneModels.COMMON_TREE, DroneModels.PINE, DroneModels.TWISTED_TREE, DroneModels.DEAD_TREE
	]:
		for index: int in DroneModels.VARIANTS:
			names.append(DroneModels.tree(family, index))
	for choices: Array in DroneModels.BY_KIND.values():
		for name: StringName in choices:
			names.append(name)
	names.append_array(DroneModels.WALLS)
	names.append_array(
		[&"Wall_Plaster_Straight", &"Wall_Plaster_Door_Round", &"Roof_RoundTiles_4x4"]
	)
	for name: StringName in names:
		var node: Node3D = DroneModels.instance(name)
		assert_object(node).override_failure_message(String(name)).is_not_null()
		if node != null:
			node.free()


## A prop wears its own model, else its kind's default; kinds without one keep primitives.
func test_which_model() -> void:
	var tree: DronePropSpec = _prop(&"tree", Vector3(3, 6, 3), Color.GREEN)
	assert_array(DroneModels.BY_KIND[&"tree"]).contains([DroneModels.model_of(tree)])
	tree.with_model(DroneModels.tree(DroneModels.PINE, 7))
	assert_str(DroneModels.model_of(tree)).is_equal("Pine_3")
	assert_str(DroneModels.model_of(_prop(&"crack", Vector3.ONE, Color.BLACK))).is_empty()
	assert_object(DroneModels.build(_prop(&"crack", Vector3.ONE, Color.BLACK))).is_null()


## A tree is as tall as its prop, and its leaves take the prop's colour; bark keeps its own.
func test_a_tree_fits_and_takes_the_colour() -> void:
	var leaf := Color("#7a3f9e")
	var prop: DronePropSpec = _prop(&"tree", Vector3(3, 6.5, 3), leaf)
	prop.with_model(&"CommonTree_1")
	var node: Node3D = auto_free(DroneModels.build(prop))
	assert_float(_height(node)).is_equal_approx(6.5, 0.05)
	var tinted: Array[Color] = []
	for found: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := found as MeshInstance3D
		for surface: int in mesh_node.mesh.get_surface_count():
			var material := mesh_node.get_surface_override_material(surface) as ShaderMaterial
			if material != null:
				tinted.append(material.get_shader_parameter(&"tint"))
	assert_array(tinted).is_equal([leaf])


## A ruined wall is a row of panels as long and high as its prop.
func test_a_ruined_wall() -> void:
	var node: Node3D = auto_free(
		DroneModels.build(_prop(&"ruin_wall", Vector3(6.0, 2.5, 0.6), Color.GRAY))
	)
	assert_int(node.get_child_count()).is_equal(3)
	assert_float(_height(node)).is_equal_approx(2.5, 0.2)


## The thermal camera's house has walls and a roof.
func test_a_house() -> void:
	var node: Node3D = auto_free(DroneModels.house(Vector3(3.2, 2.4, 3.2)))
	assert_int(node.find_children("*", "MeshInstance3D", true, false).size()).is_greater(8)
