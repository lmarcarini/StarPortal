class_name PlanFrames
extends RefCounted
## Flat shapes the plan puts on the 3D floor (M16-12): the outline of a footprint (the amber
## selection, the cursor), a translucent slab over it (the placing ghost, the POWER tint) and
## a bar along a cell edge (the DOOR tool). Unshaded, just above the floor, no shadows. Each
## builder returns a node ready to add; cells are plan cells (a Rect2i of cells).
## Design: docs/content/base-3d.md section 2

## Height of the shapes above the floor, metres.
const LIFT_M: float = 0.07
## Width of an outline strip and of an edge bar, metres.
const STRIP_M: float = 0.32
## Thickness of a slab, metres.
const SLAB_M: float = 0.05


## An outline of [param cells] in [param color].
static func outline(cells: Rect2i, color: Color, width: float = STRIP_M) -> Node3D:
	var root := Node3D.new()
	var size: Vector2 = Vector2(cells.size) * BaseKit.CELL_M
	var centre: Vector3 = _centre(cells, LIFT_M)
	var half: Vector2 = size * 0.5
	var material: StandardMaterial3D = _material(color)
	for side: int in 4:
		var along_x: bool = side < 2
		var sign_of: float = -1.0 if side % 2 == 0 else 1.0
		var strip := (
			Vector3(size.x + width, SLAB_M, width) if along_x else Vector3(width, SLAB_M, size.y)
		)
		var at: Vector3 = (
			Vector3(0.0, 0.0, sign_of * half.y) if along_x else Vector3(sign_of * half.x, 0.0, 0.0)
		)
		root.add_child(_box(strip, centre + at, material))
	return root


## A translucent slab over [param cells] in [param color] (its alpha is the tint).
static func slab(cells: Rect2i, color: Color, height: float = SLAB_M) -> MeshInstance3D:
	var size := Vector3(cells.size.x * BaseKit.CELL_M, height, cells.size.y * BaseKit.CELL_M)
	return _box(size, _centre(cells, LIFT_M * 0.5), _material(color))


## A bar along side [param side] (RoomDoorState.STEPS order) of [param cell], the DOOR tool's edge.
static func edge(cell: Vector2i, side: int, color: Color) -> MeshInstance3D:
	var half: float = BaseKit.CELL_M * 0.5
	var step: Vector2i = RoomDoorState.STEPS[side]
	var middle: Vector3 = (
		BaseKit.cell_center(cell) + Vector3(step.x * half, LIFT_M * 2.0 + 0.12, step.y * half)
	)
	var size := Vector3(STRIP_M * 2.0, SLAB_M * 6.0, BaseKit.CELL_M * 0.85)
	if step.y != 0:
		size = Vector3(BaseKit.CELL_M * 0.85, SLAB_M * 6.0, STRIP_M * 2.0)
	return _box(size, middle, _material(color))


## A small upright marker at world [param at] (a squad), [param color].
static func marker(at: Vector3, color: Color) -> MeshInstance3D:
	return _box(Vector3(0.9, 1.4, 0.9), at + Vector3(0.0, 0.7, 0.0), _material(color, false))


static func _centre(cells: Rect2i, height: float) -> Vector3:
	var middle: Vector2 = Vector2(cells.position) + Vector2(cells.size - Vector2i.ONE) * 0.5
	return Vector3(middle.x * BaseKit.CELL_M, height, middle.y * BaseKit.CELL_M)


static func _box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _material(color: Color, fade: bool = true) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if fade and color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material
