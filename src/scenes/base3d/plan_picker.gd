class_name PlanPicker
extends RefCounted
## Turns a point on the 3D view into a position on the base floor (M16-12): a ray through the
## camera against the floor plane (y = 0), in the cell units the 2D plan uses (cell (x, y) is
## [x, x + 1) by [y, y + 1)), so the plan's selection, placing and door code works unchanged.
## Pure apart from the camera it is given.
## Design: docs/content/base-3d.md section 2


## The floor position under [param point] (viewport pixels of [param camera]'s view), in cell
## units; far off the grid when the ray misses the floor.
static func spot(camera: Camera3D, point: Vector2) -> Vector2:
	var origin: Vector3 = camera.project_ray_origin(point)
	var along: Vector3 = camera.project_ray_normal(point)
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(origin, along)
	if hit == null:
		return Vector2(-1000.0, -1000.0)
	var at: Vector3 = hit
	return to_spot(at)


## The cell-unit position of world point [param world] (its height is ignored).
static func to_spot(world: Vector3) -> Vector2:
	return Vector2(world.x, world.z) / BaseKit.CELL_M + Vector2(0.5, 0.5)


## The world point at the floor under cell-unit position [param spot].
static func to_world(spot_in_cells: Vector2, height: float = 0.0) -> Vector3:
	var at: Vector2 = (spot_in_cells - Vector2(0.5, 0.5)) * BaseKit.CELL_M
	return Vector3(at.x, height, at.y)
