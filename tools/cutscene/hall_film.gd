extends Node3D
## Films the Gate hall for the opening video: the still Ring in today's hall, from the same place
## as the mine shot it cuts from, with a slow push in. Writes hall_0000.png onwards into
## HALL_OUT. Not part of the game. Run under a display (xvfb-run) with --rendering-driver
## opengl3 and a 1920x1080 window. HALL_FRAMES sets how many (default 156).

const HALL: PackedScene = preload("res://src/scenes/stations/gate_hall.tscn")
## The Ring's centre in the hall, and the camera's place and target in the mine shot measured
## from the Ring's centre (tools/cutscene/shots.py, Reveal), in metres.
const RING: Vector3 = Vector3(0.0, 4.9, 0.0)
const FROM: Vector3 = Vector3(0.0, -2.52, 15.2)
const AT: Vector3 = Vector3(0.0, -0.37, 0.0)
const PUSH: float = 1.5
const FOV: float = 42.6

var _camera: Camera3D = Camera3D.new()


func _ready() -> void:
	var hall: Node3D = HALL.instantiate() as Node3D
	add_child(hall)
	var place: Node3D = hall.get_node(^"Ring") as Node3D
	print("ring node at ", place.global_position)
	var ring: RingModel = RingModel.new()
	add_child(ring)
	ring.global_position = RING
	get_viewport().msaa_3d = Viewport.MSAA_4X
	get_viewport().scaling_3d_scale = 1.5  # drawn larger and scaled down: clean thin edges
	_camera.fov = FOV
	add_child(_camera)
	_camera.make_current()
	_film.call_deferred()


func _film() -> void:
	var out: String = OS.get_environment("HALL_OUT")
	var asked: String = OS.get_environment("HALL_FRAMES")
	var frames: int = int(asked) if asked != "" else 156
	var total: float = 155.0
	for i: int in 12:
		await get_tree().process_frame
	for frame: int in frames:
		var pushed: Vector3 = FROM * (1.0 - PUSH / FROM.length() * frame / total)
		_camera.look_at_from_position(RING + pushed, RING + AT)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/hall_%04d.png" % [out, frame])
	get_tree().quit()
