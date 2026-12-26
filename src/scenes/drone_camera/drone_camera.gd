class_name DroneCamera
extends Node
## The Drone's camera: renders a DroneSetSpec at DronePhotoRules.SIZE in its own world, through
## the feed shader (light scanlines, grain, a vignette, no grey wash) with the timestamp over
## it. [method framed] builds that picture as a SubViewport, which the Drone's live feed
## (DroneFeed) shows and moves the camera in, so a photo and the feed are the same image.
## [method capture] is the one-shot photo: build it, add it to the tree, capture, free it.
## Needs a renderer; under the headless display driver [method capture] returns null.
## Bible: docs/content/act1-locations.md section 6 (way 1); location-record.md section 4 (Step 3)

const _FEED_SHADER: String = "res://src/ui/camera/feed_shader.gdshader"
const _SPEC_META: StringName = &"set_values"
## Frames to wait after the set is added, so the renderer draws it fully.
const _SETTLE_FRAMES: int = 3
## The stamp's font size, at the photo's height.
const _STAMP_SIZE: int = 26


## True when this display driver can draw (false for headless).
static func can_render() -> bool:
	return DisplayServer.get_name() != "headless"


## Returns the framed picture of [param spec] with [param stamp] on it: an outer SubViewport
## (the set's own world drawn through the feed shader, then the stamp) of DronePhotoRules.SIZE.
## The set's camera is the node "Inner/DroneSet/Camera".
static func framed(spec: DroneSetSpec, stamp: String) -> SubViewport:
	var inner := SubViewport.new()
	inner.name = &"Inner"
	inner.size = DronePhotoRules.SIZE
	inner.own_world_3d = true
	inner.msaa_3d = Viewport.MSAA_4X
	inner.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var set_root: Node3D = DroneSetRenderer.build(spec)
	inner.add_child(set_root)
	(set_root.get_node("Camera") as Camera3D).make_current()
	var outer := SubViewport.new()
	outer.size = DronePhotoRules.SIZE
	outer.transparent_bg = false
	outer.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	outer.add_child(inner)
	var picture := TextureRect.new()
	picture.name = &"Screen"
	picture.texture = inner.get_texture()
	picture.size = Vector2(DronePhotoRules.SIZE)
	var material := ShaderMaterial.new()
	material.shader = DroneAssets.shader(_FEED_SHADER)
	material.set_shader_parameter(&"scanline_strength", 0.08)
	material.set_shader_parameter(&"grain_strength", 0.025)
	material.set_shader_parameter(&"bloom", 0.2)
	material.set_shader_parameter(&"lines", float(DronePhotoRules.SIZE.y) / 3.0)
	material.set_shader_parameter(&"wash", 0.0)
	material.set_shader_parameter(&"vignette", 0.35)
	material.set_shader_parameter(&"specks", spec.specks)
	picture.material = material
	outer.add_child(picture)
	outer.add_child(_stamp(stamp))
	outer.set_meta(_SPEC_META, spec.to_array())
	return outer


## Makes [param picture] draw its next frame only: it is ready to show, and costs nothing while
## it waits.
static func draw_once(picture: SubViewport) -> void:
	_set_update(picture, SubViewport.UPDATE_ONCE)


## Makes [param picture] draw every frame, stamped [param stamp].
static func draw_always(picture: SubViewport, stamp: String) -> void:
	(picture.get_node(^"Stamp") as Label).text = stamp
	_set_update(picture, SubViewport.UPDATE_ALWAYS)


## True when [param picture] is of the set [param spec].
static func is_of(picture: SubViewport, spec: DroneSetSpec) -> bool:
	return picture.get_meta(_SPEC_META, []) == spec.to_array()


static func _set_update(picture: SubViewport, mode: SubViewport.UpdateMode) -> void:
	(picture.get_node(^"Inner") as SubViewport).render_target_update_mode = mode
	picture.render_target_update_mode = mode


## Returns the camera of a picture [method framed] built.
static func camera_of(picture: SubViewport) -> Camera3D:
	return picture.get_node_or_null(^"Inner/DroneSet/Camera") as Camera3D


## Puts [param team] (DroneTeam.create; null for nobody) in the set of a picture
## [method framed] built.
static func add_team(picture: SubViewport, team: DroneTeam) -> void:
	if team != null:
		picture.get_node(^"Inner/DroneSet").add_child(team)


## The 3D part of a picture [method framed] built.
static func inner_of(picture: SubViewport) -> SubViewport:
	return picture.get_node(^"Inner") as SubViewport


## Turns the thermal camera (DroneThermal and the shader's thermal palette) of a picture
## [method framed] built on or off.
static func set_thermal(picture: SubViewport, on: bool) -> void:
	DroneThermal.set_on(picture.get_node_or_null(^"Inner/DroneSet"), on)
	var screen := picture.get_node_or_null(^"Screen") as TextureRect
	if screen != null and screen.material is ShaderMaterial:
		(screen.material as ShaderMaterial).set_shader_parameter(&"thermal", 1.0 if on else 0.0)


## Renders [param spec] and returns the photo with [param stamp] on it; null when it cannot draw.
## [param team] (DroneTeam.create) is in the picture when given. The camera node must be in the
## scene tree.
func capture(spec: DroneSetSpec, stamp: String, team: DroneTeam = null) -> Image:
	if not can_render() or not is_inside_tree():
		if team != null:
			team.free()
		return null
	var outer: SubViewport = framed(spec, stamp)
	add_team(outer, team)
	add_child(outer)
	while team != null and StaffSprite3D.pending() > 0:
		StaffSprite3D.build_next()
	for frame: int in _SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = outer.get_texture().get_image()
	outer.queue_free()
	return image


static func _stamp(text: String) -> Label:
	var label := Label.new()
	label.name = &"Stamp"
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.position = Vector2(20, 14)
	label.add_theme_font_size_override(&"font_size", _STAMP_SIZE)
	label.add_theme_color_override(&"font_shadow_color", Color.BLACK)
	label.add_theme_constant_override(&"shadow_offset_x", 2)
	label.add_theme_constant_override(&"shadow_offset_y", 2)
	return label
