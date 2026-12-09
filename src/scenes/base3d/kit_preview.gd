extends Node3D
## Preview of the Base's 3D kit (M16-08): a 3 x 2 room with one door and a short corridor,
## drawn with BaseKit pieces through MultiMeshInstance3D, under a three-quarter camera.
## Run it to check scale and tint; the base builder (later cards) uses the same helpers.

const _N: int = 0
const _E: int = 1
const _S: int = 2
const _W: int = 3

var _kit: BaseKit = BaseKit.new()


func _ready() -> void:
	_build_room()
	_build_corridor()
	_add_light_and_camera()


func _build_room() -> void:
	var cells: Array[Vector2i] = []
	for x: int in 3:
		for y: int in 2:
			cells.append(Vector2i(x, y))
	_draw(BaseKit.FLOOR, _floors(cells))
	var walls: Array[Transform3D] = []
	var frames: Array[Transform3D] = []
	for cell: Vector2i in cells:
		for side: int in 4:
			var out: Vector2i = cell + _dir(side)
			if out.x >= 0 and out.x < 3 and out.y >= 0 and out.y < 2:
				continue
			if (cell == Vector2i(2, 0) and side == _E) or (cell == Vector2i(1, 1) and side == _S):
				frames.append(BaseKit.door_transform(cell, side))
			else:
				walls.append(BaseKit.wall_transform(cell, side))
	_draw(BaseKit.WALL, walls)
	_draw(BaseKit.DOOR_FRAME, frames)
	_draw(BaseKit.DOOR, frames)
	var corners: Array[Transform3D] = []
	for corner: int in 4:
		var cell: Vector2i = [Vector2i(0, 0), Vector2i(2, 0), Vector2i(2, 1), Vector2i(0, 1)][corner]
		corners.append(BaseKit.corner_transform(cell, corner))
	_draw(BaseKit.WALL_CORNER_OUTER, corners)


func _build_corridor() -> void:
	var cells: Array[Vector2i] = [Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0)]
	_draw(BaseKit.HALL_FLOOR, _floors(cells))
	var walls: Array[Transform3D] = []
	for cell: Vector2i in cells:
		walls.append(BaseKit.wall_transform(cell, _N))
		walls.append(BaseKit.wall_transform(cell, _S))
	_draw(BaseKit.SHORT_WALL, walls)


func _floors(cells: Array[Vector2i]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for cell: Vector2i in cells:
		out.append(BaseKit.floor_transform(cell))
	return out


func _dir(side: int) -> Vector2i:
	return [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][side]


func _draw(piece: StringName, transforms: Array[Transform3D]) -> void:
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = _kit.mesh(piece)
	multi.instance_count = transforms.size()
	for i: int in transforms.size():
		multi.set_instance_transform(i, transforms[i])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multi
	add_child(node)


func _add_light_and_camera() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.07)
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.45, 0.5, 0.58)
	sky_material.sky_horizon_color = Color(0.6, 0.6, 0.6)
	sky_material.ground_bottom_color = Color(0.25, 0.25, 0.27)
	sky_material.ground_horizon_color = Color(0.5, 0.5, 0.5)
	var sky: Sky = Sky.new()
	sky.sky_material = sky_material
	env.sky = sky
	# The kit's metals only show up with something to reflect, so the sky lights and reflects.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var cam: Camera3D = Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.position = Vector3(10.0, 15.0, 15.0)
	cam.look_at(Vector3(4.5, 0.0, 1.5))
