class_name LoadingGate
extends TextureRect
## The loading screen's small gate: the Ring with light running round its eight lamps. Two
## pictures of the Ring (tools/gate/render_loading_gate.gd), lamps out and lamps lit, mixed lamp
## by lamp in a shader. With ambient movement off, every lamp stays lit.
## Bible: docs/bible/art-and-audio.md#ui-and-typography

## Lamps the light passes in a second.
const LAMPS_PER_SECOND: float = 3.6
## The longest step taken at once, in seconds: building the game holds the picture for a
## moment, and the light then goes on from where it was instead of jumping.
const MAX_STEP: float = 0.05

var _phase: float = 0.0


func _init() -> void:
	texture = preload("res://art/ui/loading/gate_dark.png")
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = preload("res://src/scenes/loading/loading_gate.gdshader")
	look.set_shader_parameter(&"lit", preload("res://art/ui/loading/gate_lit.png"))
	material = look


func _ready() -> void:
	var moving: bool = Settings.get_bool(&"display", &"ambient_movement")
	(material as ShaderMaterial).set_shader_parameter(&"steady", 0.0 if moving else 1.0)
	set_process(moving)


func _process(delta: float) -> void:
	advance(delta)


## Moves the light on by [param delta] seconds, at most [constant MAX_STEP].
func advance(delta: float) -> void:
	var step: float = minf(delta, MAX_STEP) * LAMPS_PER_SECOND
	_phase = fposmod(_phase + step, RingLook.SEALS)
	(material as ShaderMaterial).set_shader_parameter(&"phase", _phase)


## Where the light is, in lamps clockwise from the first right of the top.
func phase() -> float:
	return _phase
