## Draws the still the window opens on (application/boot_splash in project.godot) from the main
## menu's own splash (MenuSplash) with the gate's lamps out, so the two match. Run it again after
## a change to either. Needs a renderer:
## godot --path . --resolution 1920x1080 -s res://tools/gate/render_splash.gd
extends SceneTree

const OUT: String = "res://art/ui/loading/boot_splash.png"
const SIZE: Vector2i = Vector2i(1920, 1080)


func _initialize() -> void:
	_render.call_deferred()


func _render() -> void:
	var view := SubViewport.new()
	view.size = SIZE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	# Loaded here: the splash needs the autoloads, which are not there when this script compiles.
	var splash: Node = (load("res://src/scenes/main_menu/menu_splash.gd") as GDScript).new()
	view.add_child(splash)
	splash.set_process(false)
	var gate: CanvasItem = splash.get(&"gate")
	gate.set_process(false)
	gate.material = null
	for _frame: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_png(OUT)
	quit()
