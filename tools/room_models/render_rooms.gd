extends Node
## Renders the small room models of the Base's build tray (art/ui/rooms/<def id>.png): each
## buildable room alone, built and dressed, from the Base view's own angle on a clear ground.
## Run it after a room's dressing changes:
## godot --rendering-driver opengl3 res://tools/room_models/render_rooms.tscn
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)

const OUT: String = "res://art/ui/rooms/%s.png"
const RENDER: Vector2i = Vector2i(1024, 768)
const PICTURE: Vector2i = Vector2i(256, 192)
const ORIGIN: Vector2i = Vector2i(10, 6)

var _defs: Dictionary = {}
var _viewport: SubViewport = SubViewport.new()
var _shell: BaseShell3D = BaseShell3D.new()
var _dressing: BaseDressing3D = BaseDressing3D.new()
var _floors: RoomFloors3D = RoomFloors3D.new()
var _camera: Camera3D = Camera3D.new()


func _ready() -> void:
	for def: DefBase in Registry.get_all_of(RoomDef):
		_defs[def.id] = def
	_build_stage()
	for id: StringName in BuildPalette.ROOMS:
		await _render(id)
	get_tree().quit()


func _build_stage() -> void:
	_viewport.size = RENDER
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	var environment: WorldEnvironment = WorldEnvironment.new()
	environment.environment = load("res://src/scenes/base3d/base_environment.tres")
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 1.0
	_camera.far = 400.0
	for node: Node in [environment, BaseLights.new(), _shell, _floors, _dressing, _camera]:
		_viewport.add_child(node)


func _render(id: StringName) -> void:
	var base: BaseState = StartingBase.build(Registry.balance())
	base.rooms.clear()
	var room: RoomState = base.add_room(id, 1, ORIGIN)
	room.build_ticks_left = 0
	room.powered_on = true
	_shell.setup(base, _defs, 1)
	for piece: StringName in [ShellPlan.ROCK, ShellPlan.BARE_FLOOR]:
		_shell.node_of(piece).visible = false
	_dressing.setup(base, _defs, 1)
	_floors.setup(base, _defs, 1)
	var def: RoomDef = _defs[id]
	_aim(BaseRules.footprint(room, def))
	for frame: int in 3:
		await RenderingServer.frame_post_draw
	var image: Image = _viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var error: Error = _fitted(image).save_png(OUT % id)
	print("room model %s: %s" % [id, error_string(error)])


func _aim(cells: Rect2i) -> void:
	var middle: Vector2 = Vector2(cells.position) + Vector2(cells.size - Vector2i.ONE) * 0.5
	var target: Vector3 = Vector3(middle.x, 0.0, middle.y) * BaseKit.CELL_M
	var pitch: float = deg_to_rad(BaseCamera.PITCH_DEG)
	var away: Vector3 = Vector3(1, 0, 1).normalized() * cos(pitch) + Vector3.UP * sin(pitch)
	_camera.position = target + away * BaseCamera.DISTANCE
	_camera.basis = Basis.looking_at(-away, Vector3.UP)
	_camera.size = (cells.size.x + cells.size.y) * BaseKit.CELL_M * 0.9


## The drawn part of [param image], scaled to fill the picture and centred on it.
func _fitted(image: Image) -> Image:
	var used: Image = image.get_region(image.get_used_rect())
	var share: float = minf(
		float(PICTURE.x) / used.get_width(), float(PICTURE.y) / used.get_height()
	)
	var size: Vector2i = Vector2i((Vector2(used.get_size()) * share).floor())
	used.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	var out: Image = Image.create(PICTURE.x, PICTURE.y, false, Image.FORMAT_RGBA8)
	out.blit_rect(used, Rect2i(Vector2i.ZERO, size), (PICTURE - size) / 2)
	return out
