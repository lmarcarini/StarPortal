## Draws the loading screen's gate (LoadingGate) from the game's own Ring: the same picture twice,
## with every lamp out and with every lamp lit. The screen mixes the two round the Ring.
## Needs a renderer:
## godot --path . -s res://tools/gate/render_loading_gate.gd
extends SceneTree

const OUT: String = "res://art/ui/loading/gate_%s.png"
## Pixels drawn, and saved (drawn larger for smooth edges).
const DRAWN: int = 1536
const SAVED: int = 384
## The camera's height in metres, a little more than the Ring with its clamps.
const VIEW_SIZE: float = 9.6
const LAMP_COLOUR: Color = Color(1.0, 0.62, 0.22)


func _initialize() -> void:
	_render.call_deferred()


func _render() -> void:
	var view := SubViewport.new()
	view.size = Vector2i.ONE * DRAWN
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	# Loaded here: the Ring needs the autoloads, which are not there when this script compiles.
	var build: GDScript = load("res://src/scenes/stations/ring/ring_3d_build.gd")
	var ring := Node3D.new()
	view.add_child(ring)
	build.call(&"body", ring)
	ring.get_node(^"GateCradle").free()
	var locks: Array[Node3D] = build.call(&"locks", ring)
	_add_stage(view)
	var glow: Array[Light3D] = []
	for lock: Node3D in locks:
		build.call(&"set_lock", lock, 1.0, false)
		var lens: MeshInstance3D = lock.get_node(^"Lens")
		glow.append(_add_glow(view, lens.global_transform * lens.get_aabb().get_center()))
	for lit: bool in [false, true]:
		for light: Light3D in glow:
			light.visible = lit
		for lock: Node3D in locks:
			var lens: MeshInstance3D = build.call(&"lens_of", lock)
			lens.material_override = _lit_lens() if lit else build.get(&"lamp_off")
		for _frame: int in 4:
			await process_frame
		var picture: Image = view.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(SAVED, SAVED, Image.INTERPOLATE_LANCZOS)
		picture.save_png(OUT % ("lit" if lit else "dark"))
	quit()


func _add_stage(view: SubViewport) -> void:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = VIEW_SIZE
	camera.position = Vector3(0.0, 0.0, 20.0)
	view.add_child(camera)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color.BLACK
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.55, 0.6, 0.7)
	world.environment.ambient_light_energy = 0.25
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment.tonemap_white = 4.0
	view.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-50.0, -25.0, 0.0)
	key.light_color = Color(1.0, 0.9, 0.78)
	key.light_energy = 1.1
	view.add_child(key)


func _add_glow(view: SubViewport, lens: Vector3) -> Light3D:
	var light := OmniLight3D.new()
	light.light_color = LAMP_COLOUR
	light.light_energy = 4.0
	light.omni_range = 2.6
	light.position = lens + Vector3(0.0, 0.0, 0.9)
	view.add_child(light)
	return light


## The lit lens: amber, softer than the hall's, which the hall's own glow finishes.
func _lit_lens() -> StandardMaterial3D:
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = Color(3.0, 1.9, 0.8)
	return glass
