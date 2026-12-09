class_name DroneCamera
extends Node
## The Drone's camera: renders a DroneSetSpec at 320 x 240 in its own world, through the feed
## shader (scanlines, grain, bloom) with the timestamp over it, and returns the picture as an
## Image. One-shot: build it, add it to the tree, [method capture], free it. Needs a renderer;
## under the headless display driver [method capture] returns null.
## Bible: docs/content/act1-locations.md section 6 (way 1)

const _FEED_SHADER: String = "res://src/ui/camera/feed_shader.gdshader"
## Frames to wait after the set is added, so the renderer draws it fully.
const _SETTLE_FRAMES: int = 3


## True when this display driver can draw (false for headless).
static func can_render() -> bool:
	return DisplayServer.get_name() != "headless"


## Renders [param spec] and returns the photo with [param stamp] on it; null when it cannot draw.
## The camera node must be in the scene tree.
func capture(spec: DroneSetSpec, stamp: String) -> Image:
	if not can_render() or not is_inside_tree():
		return null
	var inner := SubViewport.new()
	inner.size = DronePhotoRules.SIZE
	inner.own_world_3d = true
	inner.msaa_3d = Viewport.MSAA_DISABLED
	inner.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var set_root: Node3D = DroneSetRenderer.build(spec)
	inner.add_child(set_root)
	(set_root.get_node("Camera") as Camera3D).make_current()
	var outer := _framed(inner, stamp)
	add_child(outer)
	for frame: int in _SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = outer.get_texture().get_image()
	outer.queue_free()
	return image


func _framed(inner: SubViewport, stamp: String) -> SubViewport:
	var outer := SubViewport.new()
	outer.size = DronePhotoRules.SIZE
	outer.transparent_bg = false
	outer.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	outer.add_child(inner)
	var picture := TextureRect.new()
	picture.texture = inner.get_texture()
	picture.size = Vector2(DronePhotoRules.SIZE)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = load(_FEED_SHADER) as Shader
	picture.material = material
	outer.add_child(picture)
	var label := Label.new()
	label.text = stamp
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.position = Vector2(8, 4)
	label.add_theme_font_size_override(&"font_size", 12)
	label.add_theme_color_override(&"font_shadow_color", Color.BLACK)
	label.add_theme_constant_override(&"shadow_offset_x", 1)
	label.add_theme_constant_override(&"shadow_offset_y", 1)
	outer.add_child(label)
	return outer
