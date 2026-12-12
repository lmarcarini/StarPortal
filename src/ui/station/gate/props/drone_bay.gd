class_name DroneBay
extends ConsoleBay
## The drone bay of the portal console (replaces DRONE): a recessed launch bay with a grated
## floor and light strips along its sides, the Drone sitting in it (DroneModel3D, rendered in its
## own small 3D view with its rotors ticking over). Docked, the strips are blue; while the Drone
## is out the bay is empty and the strips blink amber; when it cannot fly they are dark.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## The bay's size.
const BAY_SIZE: Vector2 = Vector2(560, 200)
## The 3D view's resolution: twice the well, for a crisp drone.
const RENDER_SCALE: float = 2.0
## Strip colours.
const BLUE: Color = Color(0.35, 0.7, 1.0)
const AMBER: Color = Color(1.0, 0.68, 0.2)

const _WELL: Rect2 = Rect2(16, 16, 528, 160)

## True while the Drone sits in the bay.
var docked: bool = true
## True while the Drone is out (the strips blink amber).
var out: bool = false

var _view: SubViewport = SubViewport.new()
var _drone: DroneModel3D = DroneModel3D.new()


func _ready() -> void:
	size = BAY_SIZE
	custom_minimum_size = BAY_SIZE
	_view.name = "DroneView"
	_view.size = Vector2i(_WELL.size * RENDER_SCALE)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	_build_scene()


func bay_name() -> String:
	return "PORTAL_BAY_DRONE"


## The Drone model in the bay.
func get_drone() -> DroneModel3D:
	return _drone


func _build_scene() -> void:
	_view.add_child(_drone)
	_drone.rotation.y = deg_to_rad(-12.0)
	var camera := Camera3D.new()
	camera.fov = 30.0
	_view.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.45, 2.35), Vector3(0, -0.08, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 1.1
	_view.add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.9, 0.4, 0.6)
	fill.light_color = BLUE
	fill.light_energy = 0.8
	fill.omni_range = 2.5
	_view.add_child(fill)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.32, 0.35, 0.4)
	var world := WorldEnvironment.new()
	world.environment = environment
	_view.add_child(world)


func _paint_bay() -> void:
	PanelPaint.face(self, Rect2(Vector2.ZERO, size))
	PanelPaint.screws(self, Rect2(Vector2.ZERO, size))
	PanelPaint.recess(self, _WELL)
	for x: float in range(int(_WELL.position.x) + 30, int(_WELL.end.x) - 20, 22):
		draw_line(
			Vector2(x, _WELL.position.y + 40),
			Vector2(x - 14, _WELL.end.y - 4),
			Color(1, 1, 1, 0.05),
			2.0
		)
	var lit: bool = docked or (out and fmod(get_time() * 1.6, 1.0) < 0.6)
	var strip: Color = AMBER if out else BLUE
	for x: float in [_WELL.position.x + 10, _WELL.end.x - 16]:
		var bar: Rect2 = Rect2(x, _WELL.position.y + 28, 6, _WELL.size.y - 44)
		draw_rect(bar, Color(strip, 0.9) if lit and can_act() else Color(strip, 0.08))
		if lit and can_act():
			draw_rect(bar.grow(5.0), Color(strip, 0.08))
	_drone.visible = docked
	if docked:
		draw_texture_rect(_view.get_texture(), _WELL, false)
	PanelPaint.stencil(self, Vector2(_WELL.position.x + 30, _WELL.end.y + 18), "DRONE BAY 1", 14)
