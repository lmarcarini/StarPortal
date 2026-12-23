class_name DroneModels
extends RefCounted
## The kit models a Drone set's props wear (CC0 Quaternius kits: art/3d/nature for trees, shrubs,
## grass, rocks and fungus, art/3d/village for ruined walls and the thermal camera's houses). A
## prop's model is its DronePropSpec.model, else its kind's default, varied by where it stands.
## The model is scaled to the prop's size, and its leaves, grass, caps and rock are recoloured to
## the prop's colour (drone_tinted.gdshader) so a world keeps its own palette; bark keeps its own.
## Kinds without a model return null and keep their primitives.
## Bible: docs/content/act1-locations.md section 6 (way 1, props)

const NATURE: String = "res://art/3d/nature/%s.gltf"
const VILLAGE: String = "res://art/3d/village/%s.gltf"
## Tree families (each has variants 1 to 5).
const COMMON_TREE: StringName = &"CommonTree"
const PINE: StringName = &"Pine"
const TWISTED_TREE: StringName = &"TwistedTree"
const DEAD_TREE: StringName = &"DeadTree"
const VARIANTS: int = 5
## Default models by kind; a list is picked from by the prop's place.
const BY_KIND: Dictionary[StringName, Array] = {
	&"tree": [&"CommonTree_1", &"CommonTree_2", &"CommonTree_3", &"CommonTree_4", &"CommonTree_5"],
	&"fungus": [&"Mushroom_Common", &"Mushroom_Laetiporus"],
	&"shrub": [&"Bush_Common", &"Plant_1_Big", &"Fern_1"],
	&"tuft": [&"Grass_Wispy_Tall", &"Grass_Common_Tall", &"Plant_7_Big"],
	&"rock": [&"Rock_Medium_1", &"Rock_Medium_2", &"Rock_Medium_3"],
	&"stone_block": [&"Prop_Brick1", &"Prop_Brick2", &"Prop_Brick3", &"Prop_Brick4"],
	&"ruin_column": [&"Corner_Exterior_Brick"],
}
## Kinds fitted to their size on every axis (the rest keep their shape and fit by height).
const STRETCHED: Array[StringName] = [&"rock", &"stone_block", &"ruin_column", &"shrub", &"tuft"]
## Surfaces that take the prop's colour, by the start of their material's name.
const TINTED: Array[String] = ["Leaves", "Leaf", "Grass", "Mushrooms", "Rocks", "MI_"]
## A ruined wall is a row of these, each WALL_WIDTH wide and WALL_HEIGHT high.
const WALLS: Array[StringName] = [
	&"Wall_UnevenBrick_Straight", &"Wall_UnevenBrick_Window_Wide_Round", &"Wall_Arch"
]
const WALL_WIDTH: float = 2.0
const WALL_HEIGHT: float = 3.12
const _SHADER: String = "res://src/scenes/drone_camera/drone_tinted.gdshader"

static var _scenes: Dictionary[String, PackedScene] = {}
static var _means: Dictionary[Texture2D, Color] = {}
static var _meshes: Dictionary[String, Mesh] = {}
static var _tinted: Dictionary[String, ShaderMaterial] = {}


## The tree [param family] variant for the [param index]th tree of a stand (1 to VARIANTS).
static func tree(family: StringName, index: int) -> StringName:
	return StringName("%s_%d" % [family, posmod(index, VARIANTS) + 1])


## The model [param prop] wears: its own, else its kind's default picked by its place; &"" when
## its kind has none.
static func model_of(prop: DronePropSpec) -> StringName:
	if not prop.model.is_empty():
		return prop.model
	var choices: Array = BY_KIND.get(prop.kind, [])
	if choices.is_empty():
		return &""
	var place: int = absi(roundi(prop.position.x * 7.0) * 31 + roundi(prop.position.z * 7.0))
	return choices[place % choices.size()]


## The node of [param prop] built from its kit model, or null when it has none.
static func build(prop: DronePropSpec) -> Node3D:
	if prop.kind == &"ruin_wall":
		return _wall(prop)
	var model: StringName = model_of(prop)
	if model.is_empty():
		return null
	var node: Node3D = instance(model)
	if node == null:
		return null
	node.scale = fit_scale(prop, _bounds(node))
	tint(node, prop.color)
	return node


## A new node of kit model [param model] (from the nature kit, else the village kit); null when
## neither has it.
static func instance(model: StringName) -> Node3D:
	var scene: PackedScene = _scene(model)
	return scene.instantiate() as Node3D if scene != null else null


## Recolours the leaves, grass, caps, rock and stone of every mesh under [param node] to
## [param colour].
static func tint(node: Node, colour: Color) -> void:
	for found: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := found as MeshInstance3D
		for surface: int in mesh_node.mesh.get_surface_count():
			var own := mesh_node.mesh.surface_get_material(surface) as BaseMaterial3D
			if own != null and _is_tinted(own) and own.albedo_texture != null:
				mesh_node.set_surface_override_material(surface, _tinted_of(own, colour))


## The scale that fits a model of bounds [param box] to [param prop]'s size: by height alone, or
## on every axis for the STRETCHED kinds.
static func fit_scale(prop: DronePropSpec, box: AABB) -> Vector3:
	if box.size.y <= 0.0:
		return Vector3.ONE
	if not STRETCHED.has(prop.kind):
		return Vector3.ONE * (prop.size.y / box.size.y)
	return Vector3(
		prop.size.x / maxf(box.size.x, 0.01),
		prop.size.y / box.size.y,
		prop.size.z / maxf(box.size.z, 0.01)
	)


## The mesh of kit model [param model] with its leaves, grass, caps, rock and stone in
## [param colour], for drawing many at once (DroneOutlandMesh); null when no kit has it.
static func tinted_mesh(model: StringName, colour: Color) -> Mesh:
	var key: String = "%s_%s" % [model, colour.to_html(false)]
	if _meshes.has(key):
		return _meshes[key]
	var node: Node3D = instance(model)
	if node == null:
		return null
	var found: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = null
	if not found.is_empty():
		mesh = (found[0] as MeshInstance3D).mesh.duplicate() as Mesh
		for surface: int in mesh.get_surface_count():
			var own := mesh.surface_get_material(surface) as BaseMaterial3D
			if own != null and _is_tinted(own) and own.albedo_texture != null:
				mesh.surface_set_material(surface, _tinted_of(own, colour))
	node.free()
	_meshes[key] = mesh
	return mesh


## A house of the thermal camera's settlement, [param size] across: four plaster walls of two
## panels each, a door, and a tiled roof.
static func house(size: Vector3) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.scale = Vector3.ONE * (size.x / (WALL_WIDTH * 2.0))
	root.add_child(body)
	for side: int in 4:
		var turn: float = side * PI / 2.0
		for panel: int in 2:
			var name: StringName = (
				&"Wall_Plaster_Door_Round" if side == 0 and panel == 0 else &"Wall_Plaster_Straight"
			)
			var wall: Node3D = instance(name)
			if wall == null:
				continue
			var along: float = (panel - 0.5) * WALL_WIDTH
			wall.position = Vector3(along, 0, WALL_WIDTH).rotated(Vector3.UP, turn)
			wall.rotation.y = turn
			body.add_child(wall)
	var roof: Node3D = instance(&"Roof_RoundTiles_4x4")
	if roof != null:
		roof.position.y = WALL_HEIGHT
		body.add_child(roof)
	return root


## A ruined wall: a row of brick wall panels as long and high as [param prop], in its colour.
static func _wall(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var count: int = maxi(roundi(prop.size.x / WALL_WIDTH), 1)
	var place: int = absi(roundi(prop.position.x * 5.0) + roundi(prop.position.z * 3.0))
	for index: int in count:
		var panel: Node3D = instance(WALLS[(place + index) % WALLS.size()])
		if panel == null:
			continue
		panel.position.x = (index - (count - 1) / 2.0) * WALL_WIDTH
		root.add_child(panel)
	root.scale = Vector3(prop.size.x / (count * WALL_WIDTH), prop.size.y / WALL_HEIGHT, 1.0)
	tint(root, prop.color)
	return root


static func _scene(model: StringName) -> PackedScene:
	var key: String = String(model)
	if _scenes.has(key):
		return _scenes[key]
	var scene: PackedScene = null
	for folder: String in [NATURE, VILLAGE]:
		var path: String = folder % key
		if ResourceLoader.exists(path):
			scene = load(path) as PackedScene
			break
	_scenes[key] = scene
	return scene


static func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	for found: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := found as MeshInstance3D
		var part: AABB = mesh_node.transform * mesh_node.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


static func _is_tinted(material: BaseMaterial3D) -> bool:
	for start: String in TINTED:
		if material.resource_name.begins_with(start):
			return true
	return false


static func _tinted_of(own: BaseMaterial3D, colour: Color) -> ShaderMaterial:
	var key: String = "%s_%s" % [own.resource_name, colour.to_html(false)]
	if _tinted.has(key):
		return _tinted[key]
	var made := ShaderMaterial.new()
	made.shader = DroneAssets.shader(_SHADER)
	made.set_shader_parameter(&"tint", colour)
	made.set_shader_parameter(&"albedo_texture", own.albedo_texture)
	made.set_shader_parameter(&"mean", _mean_of(own.albedo_texture))
	made.set_shader_parameter(&"alpha_cut", own.alpha_scissor_threshold)
	_tinted[key] = made
	return made


## The average colour of [param texture]'s solid pixels (measured once, on a small copy).
static func _mean_of(texture: Texture2D) -> Color:
	if _means.has(texture):
		return _means[texture]
	var mean := Color(0.5, 0.5, 0.5)
	var image: Image = texture.get_image()
	if image != null:
		if image.is_compressed():
			image.decompress()
		image.resize(32, 32, Image.INTERPOLATE_BILINEAR)
		var sum := Color(0, 0, 0, 0)
		for y: int in 32:
			for x: int in 32:
				var pixel: Color = image.get_pixel(x, y)
				if pixel.a > 0.5:
					sum += Color(pixel.r, pixel.g, pixel.b, 1.0)
		if sum.a > 0.0:
			mean = Color(sum.r / sum.a, sum.g / sum.a, sum.b / sum.a)
	_means[texture] = mean
	return mean
