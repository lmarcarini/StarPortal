class_name KnowledgeIcon
extends Control
## How well the base knows a record field, as a small dial in place of the words: an empty ring
## while Unknown, a third filled while Estimated, two thirds while Measured, full once Confirmed
## (noise audit, 2026-12-12). The words and the source ("Estimated · Drone 2 Jan") are its hover.
## Draws only.
## Bible: docs/content/location-record.md section 2 (states of knowledge)

## Side of the icon.
const SIDE: float = 14.0
## Part of the dial filled, indexed by WorldReport.Confidence.
const FILL: Array[float] = [0.0, 1.0 / 3.0, 2.0 / 3.0, 1.0]

var _knowledge: WorldReport.Confidence = WorldReport.Confidence.NONE


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP


## Shows [param knowledge], with [param note] as the hover.
func show_knowledge(knowledge: WorldReport.Confidence, note: String) -> void:
	_knowledge = knowledge
	tooltip_text = note
	queue_redraw()


## The knowledge shown.
func get_knowledge() -> WorldReport.Confidence:
	return _knowledge


func _draw() -> void:
	var centre := Vector2(SIDE / 2, SIDE / 2)
	var radius: float = SIDE / 2 - 1.5
	var ink: Color = get_theme_color(&"font_color", &"Label")
	var fill: float = FILL[_knowledge]
	if fill >= 1.0:
		draw_circle(centre, radius, ink)
	elif fill > 0.0:
		var points := PackedVector2Array([centre])
		for step: int in 17:
			var angle: float = -PI / 2 + TAU * fill * step / 16.0
			points.append(centre + Vector2(cos(angle), sin(angle)) * radius)
		draw_colored_polygon(points, ink)
	draw_arc(centre, radius, 0, TAU, 24, ink, 1.0, true)
