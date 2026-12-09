class_name BaseLights
extends Node3D
## The lights of the Base cut-away (M16-10): one warm key light (sodium orange, soft shadows) and
## a cool fill without shadows, on top of the ambient light of base_environment.tres. Both are
## placed relative to the camera (this node's yaw follows the camera's), so the shading stays the
## same whichever way the view is turned: the key comes from the camera's left, the fill from the
## right. Cheap: one shadow-casting light.
## Design: docs/content/base-3d.md section 2

## Colour and energy of the key light.
const KEYLIGHT_COLOR: Color = Color(1.0, 0.8, 0.58)
const KEYLIGHT_ENERGY: float = 0.8
## Colour and energy of the cool fill.
const FILL_COLOR: Color = Color(0.6, 0.72, 0.95)
const FILL_ENERGY: float = 0.7

## The key light.
var key := DirectionalLight3D.new()
## The fill light.
var fill := DirectionalLight3D.new()


func _init() -> void:
	name = &"BaseLights"
	key.name = &"Key"
	key.light_color = KEYLIGHT_COLOR
	key.light_energy = KEYLIGHT_ENERGY
	key.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	key.shadow_enabled = true
	key.shadow_blur = 2.5
	key.shadow_opacity = 0.75
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 220.0
	add_child(key)
	fill.name = &"Fill"
	fill.light_color = FILL_COLOR
	fill.light_energy = FILL_ENERGY
	fill.rotation_degrees = Vector3(-28.0, 150.0, 0.0)
	fill.shadow_enabled = false
	add_child(fill)


## Turns the lights with a camera that is turned [param yaw] radians (see BaseCamera.yaw).
func follow(yaw: float) -> void:
	rotation.y = yaw
