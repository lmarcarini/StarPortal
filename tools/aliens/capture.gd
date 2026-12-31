extends Node
## Takes pictures of the other peoples' 3D figures (docs/content/portraits.md, "Other peoples").
## Run: xvfb-run godot --path . res://tools/aliens/capture.tscn -- out.png faces|bodies|turn|walk
## [people] [first seed]
## faces: every role's portrait, two of each, a row a people. bodies: the same standing. turn: one
## figure of each role from four sides. walk: six moments of a stride.
## Bible: docs/content/portraits.md

const CELL := Vector2i(512, 512)
const TALL := Vector2i(420, 760)
const COLUMNS: int = 6

var _taken: Array[Image] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[1] if args.size() > 1 else "faces"
	var peoples: Array = (
		[args[2]] if args.size() > 2 and args[2] != "all" else AlienLook.ROLES.keys()
	)
	var first: int = int(args[3]) if args.size() > 3 else 1
	for people: String in peoples:
		for i: int in COLUMNS:
			await _picture(mode, people, i, first)
	var side: Vector2i = _taken[0].get_size()
	var out := Image.create_empty(
		side.x * COLUMNS, side.y * peoples.size(), false, Image.FORMAT_RGBA8
	)
	for index: int in _taken.size():
		var at := Vector2i(index % COLUMNS, index / COLUMNS) * side
		_taken[index].convert(Image.FORMAT_RGBA8)
		out.blit_rect(_taken[index], Rect2i(Vector2i.ZERO, side), at)
	print("aliens: ", error_string(out.save_png(args[0])))
	get_tree().quit()


func _picture(mode: String, people: String, index: int, first: int) -> void:
	var roles: Array = AlienLook.ROLES[people]
	var role: String = (
		roles[index % roles.size()] if mode != "walk" else roles[first % roles.size()]
	)
	var number: int = first + (index if mode in ["faces", "bodies"] else 0)
	if mode == "turn":
		role = roles[index / 4 + first - 1]
	var record: Dictionary = AlienLook.roll(people, role, "sheet-%d" % number)
	if mode == "faces":
		while PortraitStudio.picture_of(record) == null:
			await get_tree().process_frame
		var face: Image = PortraitStudio.picture_of(record).get_image()
		face.clear_mipmaps()
		_taken.append(face)
		return
	await _body(record, mode, index)


func _body(record: Dictionary, mode: String, index: int) -> void:
	var room := SubViewport.new()
	room.size = TALL
	room.own_world_3d = true
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	room.msaa_3d = Viewport.MSAA_4X
	add_child(room)
	_ground(room)
	var camera := Camera3D.new()
	camera.fov = 16.0
	camera.position = Vector3(0.0, 1.08, 8.6)
	room.add_child(camera)
	_lamp(room, PortraitStudio.LAMP, PortraitStudio.LAMP_COLOUR, 1.05).shadow_enabled = true
	_lamp(room, PortraitStudio.FILL, PortraitStudio.FILL_COLOUR, 0.2)
	var body := StaffBody3D.new()
	body.detail = PersonLook.HALL if KindredFigure.has(record) else PersonLook.NEAR
	room.add_child(body)
	body.show_record(record)
	body.set_process(false)
	var player := body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var idle: StringName = (
		&"idle" if KindredFigure.has(record) else AlienFigure.movement(record, &"idle")
	)
	player.play(StaffBody3D.OWN_WALK if mode == "walk" else idle, 0.0)
	player.seek(index / 6.0 * player.current_animation_length if mode == "walk" else 0.0, true)
	player.pause()
	var yaw: float = 0.35
	if mode == "turn":
		yaw = [0.0, -0.8, -PI / 2.0, PI][index % 4]
	elif mode == "walk":
		yaw = -1.0
	body.rotation.y = yaw
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_taken.append(room.get_texture().get_image())
	room.queue_free()


func _lamp(room: Node, from: Vector3, colour: Color, energy: float) -> DirectionalLight3D:
	var lamp := DirectionalLight3D.new()
	room.add_child(lamp)
	lamp.look_at_from_position(from, Vector3.ZERO)
	lamp.light_color = colour
	lamp.light_energy = energy
	lamp.shadow_blur = 2.0
	lamp.directional_shadow_max_distance = 12.0
	lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	return lamp


func _ground(room: Node) -> void:
	var ground := WorldEnvironment.new()
	ground.environment = Environment.new()
	ground.environment.background_mode = Environment.BG_COLOR
	ground.environment.background_color = Color.html("#1a2334")
	room.add_child(ground)
