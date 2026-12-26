class_name LabCork
extends ColorRect
## The cork board the Lab's cards are pinned to: it fills the screen behind everything.
## Bible: docs/content/interface-reference.md section 9

const _SHADER: Shader = preload("res://src/ui/lab/cork.gdshader")


func _init() -> void:
	name = &"LabCork"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = _SHADER
	material = look
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(func() -> void: look.set_shader_parameter(&"board_size", size))


## A round pin with its head at [param at] on [param item], in [param ink].
static func pin(item: CanvasItem, at: Vector2, ink: Color) -> void:
	item.draw_circle(at + Vector2(3, 5), 6.0, Color(0, 0, 0, 0.35), true, -1.0, true)
	item.draw_circle(at, 6.5, ink.darkened(0.35), true, -1.0, true)
	item.draw_circle(at - Vector2(0.5, 0.8), 5.4, ink, true, -1.0, true)
	item.draw_circle(at - Vector2(2, 2.2), 1.7, ink.lightened(0.6), true, -1.0, true)


## A thread of [param ink] from [param from] to [param to] on [param item], sagging a little.
static func thread(item: CanvasItem, from: Vector2, to: Vector2, ink: Color) -> void:
	var points: PackedVector2Array = []
	var sag: float = 4.0 + from.distance_to(to) * 0.03
	for i: int in 13:
		var t: float = i / 12.0
		points.append(from.lerp(to, t) + Vector2(0, sag * 4.0 * t * (1.0 - t)))
	var shade: PackedVector2Array = Transform2D(0.0, Vector2(2, 5)) * points
	item.draw_polyline(shade, Color(0, 0, 0, 0.4), 3.0, true)
	item.draw_polyline(points, ink, 2.6, true)
