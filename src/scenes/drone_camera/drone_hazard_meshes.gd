class_name DroneHazardMeshes
extends RefCounted
## The meshes of DroneHazardLayer's props: diseased growth, clouds of spores, swamp gas and the
## lamps of ruins that still have power. A few primitives each, sized and coloured by the prop,
## varied only by where it stands. Static; touches no scene.
## Bible: docs/content/location-record.md section 4 (photo cues)

const _SORE: Color = Color("#7d2f4a")
const _STONE: Color = Color("#6f6a62")
const _SPORES: int = 34

static var _puffs: Dictionary[String, StandardMaterial3D] = {}


## Returns the node of [param prop], or null when its kind is not one of these.
static func build(prop: DronePropSpec) -> Node3D:
	match prop.kind:
		&"blight":
			return _blight(prop)
		&"spore_cloud":
			return _spore_cloud(prop)
		&"gas_plume":
			return _gas_plume(prop)
		&"live_lamp":
			return _live_lamp(prop)
		&"live_post":
			return _live_post(prop)
	return null


## A stained mat with swollen domes on it, each with a dark sore on top.
static func _blight(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var half: float = prop.size.x / 2.0
	var mat := Vector3(prop.size.x, prop.size.y * 0.3, prop.size.z)
	root.add_child(DroneShapes.blob(mat, Vector3.ZERO, prop.color.lerp(_SORE, 0.45)))
	for index: int in 7:
		var angle: float = index * 2.4
		var out: float = half * 0.75 * sqrt(index / 7.0)
		var width: float = prop.size.x * (0.34 - index * 0.028)
		var at := Vector3(cos(angle) * out, prop.size.y * 0.2, sin(angle) * out)
		root.add_child(DroneShapes.blob(Vector3(width, width * 1.1, width), at, prop.color))
		var sore: Vector3 = at + Vector3(0, width * 0.45, 0)
		root.add_child(DroneShapes.blob(Vector3.ONE * width * 0.42, sore, _SORE))
	return root


## A drift of dull grains in their own dust. They do not shine, so they are not taken for lights.
static func _spore_cloud(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	for index: int in _SPORES:
		var angle: float = index * 2.4
		var out: float = sqrt((index + 0.5) / _SPORES) * 0.5
		var at := Vector3(cos(angle) * out, fposmod(index * 0.618, 1.0) - 0.5, sin(angle) * out)
		var size: float = 0.03 + 0.04 * fposmod(index * 0.37, 1.0)
		root.add_child(DroneShapes.blob(Vector3.ONE * size, at * prop.size, prop.color))
	for side: float in [-0.25, 0.25]:
		root.add_child(_puff(prop.size.x * 0.8, Vector3(side * prop.size.x, 0, 0), _dust(prop)))
	return root


static func _dust(prop: DronePropSpec) -> Color:
	return Color(prop.color, 0.28)


## Soft puffs that widen and thin as they rise, over a ring of bubbles.
static func _gas_plume(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	for index: int in 6:
		var share: float = index / 5.0
		var width: float = prop.size.x * lerpf(0.8, 2.0, share)
		var at := Vector3(sin(share * 4.0) * 0.4 + share * 0.8, 0.4 + share * prop.size.y, 0)
		root.add_child(_puff(width, at, Color(prop.color, lerpf(0.5, 0.2, share))))
	for index: int in 6:
		var angle: float = index * 1.9
		var at := Vector3(cos(angle), 0.0, sin(angle)) * prop.size.x * 0.35
		root.add_child(DroneShapes.blob(Vector3.ONE * 0.24, at, prop.color.darkened(0.2)))
	return root


## A lamp that burns with no flame, in a halo.
static func _live_lamp(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	root.add_child(DroneShapes.blob(prop.size, Vector3.ZERO, prop.color, true))
	root.add_child(_puff(prop.size.x * 4.5, Vector3.ZERO, Color(prop.color, 0.75)))
	return root


## A squared stone post with two burning bands and a lamp on top.
static func _live_post(prop: DronePropSpec) -> Node3D:
	var root := Node3D.new()
	var tall := Vector3(0, prop.size.y / 2.0, 0)
	root.add_child(DroneShapes.box(prop.size, tall, _STONE))
	for height: float in [0.45, 0.75]:
		var band := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(prop.size.x * 1.06, prop.size.y * 0.07, prop.size.z * 1.06)
		box.material = DroneShapes.material(prop.color, true)
		band.mesh = box
		band.position.y = prop.size.y * height
		root.add_child(band)
	root.add_child(
		_puff(prop.size.x * 3.0, Vector3(0, prop.size.y * 0.6, 0), Color(prop.color, 0.5))
	)
	return root


## A soft round glow or puff of gas that always faces the camera.
static func _puff(width: float, at: Vector3, colour: Color) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * width
	quad.material = _puff_material(colour)
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _puff_material(colour: Color) -> StandardMaterial3D:
	var key: String = colour.to_html()
	if _puffs.has(key):
		return _puffs[key]
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	var soft := GradientTexture2D.new()
	soft.gradient = fade
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 64
	soft.height = 64
	var made := StandardMaterial3D.new()
	made.albedo_color = colour
	made.albedo_texture = soft
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_puffs[key] = made
	return made
