class_name BaseSurround3D
extends Node3D
## The mountain the base is cut into: dark rock on every side of the level, level with the tops
## of its walls, so the full-screen base never ends in empty black. One mesh, four slabs.
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)

## How far the rock runs past the level's edge, metres.
const REACH: float = 160.0
const TINT: Color = Color(0.36, 0.32, 0.28)
const _COLOUR: Texture2D = preload("res://art/3d/textures/Rock030/Rock030_1K-JPG_Color.jpg")
const _NORMAL: Texture2D = preload("res://art/3d/textures/Rock030/Rock030_1K-JPG_NormalGL.jpg")

var _node: MultiMeshInstance3D = MultiMeshInstance3D.new()


func _init() -> void:
	name = &"Surround"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE
	plane.material = _material()
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = plane
	multi.instance_count = 4
	_node.multimesh = multi
	_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_node)


## Surrounds the ground rectangle [param level] (metres, x and z), rock border included.
func fit(level: Rect2) -> void:
	var slabs: Array[Rect2] = slabs_round(level)
	for i: int in slabs.size():
		var centre: Vector2 = slabs[i].get_center()
		var size: Vector3 = Vector3(slabs[i].size.x, 1.0, slabs[i].size.y)
		var at: Vector3 = Vector3(centre.x, ShellRules.WALL_HEIGHT_M, centre.y)
		_node.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(size), at))


## The four rectangles that surround [param level] out to [constant REACH], none overlapping.
static func slabs_round(level: Rect2) -> Array[Rect2]:
	var outer: Rect2 = level.grow(REACH)
	return [
		Rect2(outer.position, Vector2(outer.size.x, REACH)),
		Rect2(outer.position.x, level.end.y, outer.size.x, REACH),
		Rect2(outer.position.x, level.position.y, REACH, level.size.y),
		Rect2(level.end.x, level.position.y, REACH, level.size.y),
	]


static func _material() -> StandardMaterial3D:
	var rock: StandardMaterial3D = StandardMaterial3D.new()
	rock.albedo_color = TINT
	rock.albedo_texture = _COLOUR
	rock.normal_enabled = true
	rock.normal_texture = _NORMAL
	rock.uv1_triplanar = true
	rock.uv1_world_triplanar = true
	rock.uv1_scale = Vector3.ONE * 0.07
	rock.roughness = 1.0
	return rock
