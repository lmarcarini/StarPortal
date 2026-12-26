class_name MenuBackdrop
extends Control
## What stands behind the main menu: at first the buried Ring, still half in the salt
## ([constant BURIED]); once a team has come home, a world it visited, live in 3D
## ([MenuWorldSet]), whose Ring opens as the picture comes up. The camera drifts slowly, or not
## at all with reduced motion. A shade on the left keeps the menu's words readable over either.
## With 3D stations off the picture stays the buried Ring.
## Bible: docs/bible/art-and-audio.md#ui-and-typography

## The Ring half dug out, drawn by tools/cutscene/menu_still.py.
const BURIED: Texture2D = preload("res://art/plates/ring_buried.jpg")
## The shade behind the words: its colour, its strength at the left edge and where it ends.
const SHADE: Color = Color("#05070b")
const SHADE_STRENGTH: float = 0.88
const SHADE_END: float = 0.62
## The shade under the world's name, in the bottom right corner: how far it reaches (of the
## picture) and its strength.
const CORNER: Vector2 = Vector2(0.46, 0.34)
const CORNER_STRENGTH: float = 0.88
## Seconds the 3D picture takes to come up, and the Ring waits after it.
const FADE_SECONDS: float = 1.2
const OPEN_AFTER: float = 0.6
## The drift: the camera's sway (metres) and the still picture's zoom, and their period.
const SWAY: float = 0.35
const ZOOM: float = 0.05
const PERIOD: float = 40.0

## The world shown; &"" while it is the buried Ring.
var world_id: StringName = &""

var _still := TextureRect.new()
var _holder := SubViewportContainer.new()
var _viewport := SubViewport.new()
var _corner: TextureRect = _corner_shade()
var _camera: Camera3D = null
var _rest: Transform3D = Transform3D.IDENTITY
var _ring: RingLayer = null
var _age: float = 0.0


func _init() -> void:
	name = &"MenuBackdrop"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_still.texture = BURIED
	_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_holder.stretch = true
	_holder.visible = false
	_viewport.own_world_3d = true
	_viewport.gui_disable_input = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_holder.add_child(_viewport)
	for layer: Control in [_still, _holder, _shade(), _corner]:
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	_corner.anchor_left = 1.0 - CORNER.x
	_corner.anchor_top = 1.0 - CORNER.y


func _enter_tree() -> void:
	Settings.setting_changed.connect(_on_setting_changed)
	_apply_quality()


func _exit_tree() -> void:
	Settings.setting_changed.disconnect(_on_setting_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ring):
		_ring.free()


## Shows the world of [param facts] in place of the buried Ring, where 3D is on. The world is
## prepared out of sight in small steps ([StepDrawing]) while the Ring stays up; returns once it
## shows.
func show_world(facts: WorldFacts) -> void:
	if facts == null or not Station3D.is_enabled():
		return
	var spec: DroneSetSpec = MenuWorldSet.spec_of(facts)
	await MenuWorldSet.load_ahead(spec, get_tree())
	var world: Node3D = MenuWorldSet.build(spec)
	var steps: StepDrawing = StepDrawing.hold(_viewport)
	_viewport.add_child(world)
	_apply_quality()
	var camera := world.get_node(^"Camera") as Camera3D
	camera.make_current()
	_ring = RingLayer.new()
	(world.find_children("*", "Ring3D", false, false)[0] as Ring3D).bind(_ring)
	# The Ring opens later, and its light changes how everything near it is drawn: both now.
	if not await steps.draw() or not await steps.draw(func() -> void: _ring.open_amount = 1.0):
		return
	steps.release()
	_ring.open_amount = 0.0
	world_id = facts.world_id
	_camera = camera
	_rest = camera.transform
	_age = 0.0
	_still.visible = false
	_holder.visible = true
	_holder.modulate.a = 0.0
	_corner.visible = true


## Shows the world at full strength at once: the splash over it does the fading.
func skip_fade() -> void:
	_age = maxf(_age, FADE_SECONDS)


func _process(delta: float) -> void:
	# The first frame of a new world is long; it must not swallow the fade.
	_age += minf(delta, 0.05)
	var moves: bool = Settings.get_bool(&"display", &"ambient_movement")
	var swing: float = sin(_age * TAU / PERIOD) if moves else 0.0
	if _camera == null:
		_still.pivot_offset = _still.size * Vector2(0.72, 0.55)
		_still.scale = Vector2.ONE * (1.0 + ZOOM * (0.5 + 0.5 * swing))
		return
	_holder.modulate.a = clampf(_age / FADE_SECONDS, 0.0, 1.0)
	_camera.transform = _rest.translated_local(Vector3(swing * SWAY, 0.0, 0.0))
	if _age > FADE_SECONDS + OPEN_AFTER or not moves:
		_ring.look.phase = RingLook.Phase.OPEN
		_ring.look.seals = RingLook.SEALS
	_ring.advance(delta)


## Dark at the left edge, gone by [constant SHADE_END] of the width.
func _shade() -> TextureRect:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, SHADE_END * 0.45, SHADE_END])
	ramp.colors = PackedColorArray(
		[Color(SHADE, SHADE_STRENGTH), Color(SHADE, SHADE_STRENGTH * 0.82), Color(SHADE, 0.0)]
	)
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.width = 512
	texture.height = 4
	var shade := TextureRect.new()
	shade.name = &"Shade"
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	return shade


## Dark in the bottom right corner, gone by [constant CORNER]; shown with a world's name.
static func _corner_shade() -> TextureRect:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	ramp.colors = PackedColorArray(
		[Color(SHADE, CORNER_STRENGTH), Color(SHADE, CORNER_STRENGTH * 0.8), Color(SHADE, 0.0)]
	)
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2.ONE
	texture.fill_to = Vector2(0.0, 1.0)
	texture.width = 256
	texture.height = 256
	var shade := TextureRect.new()
	shade.name = &"CornerShade"
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.visible = false
	return shade


func _apply_quality() -> void:
	var low: bool = str(Settings.get_value(&"display", &"quality")) == "low"
	_viewport.scaling_3d_scale = Station3D.LOW_SCALE if low else 1.0
	for node: Node in _viewport.find_children("*", "WorldEnvironment", true, false):
		(node as WorldEnvironment).environment.glow_enabled = not low


func _on_setting_changed(section: StringName, key: StringName, _value: Variant) -> void:
	if section == &"display" and key == &"quality":
		_apply_quality()
