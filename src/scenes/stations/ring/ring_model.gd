class_name RingModel
extends Node3D
## Our Ring as one still object, for a close look: the body, the glyph track and the open clamps
## of [Ring3D], without its horizon, Shutter and lights. The builder is loaded when one is made:
## the content validator loads this script with no autoloads.
## Bible: docs/content/m4-core-systems.md section 5 (The artefacts screen)

const _BUILDER: String = "res://src/scenes/stations/ring/ring_3d_build.gd"


func _init() -> void:
	var builder: GDScript = load(_BUILDER) as GDScript
	builder.call(&"body", self)
	builder.call(&"locks", self)
