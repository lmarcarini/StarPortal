class_name StepDrawing
extends RefCounted
## Draws a 3D picture for the first time in small steps. The graphics card prepares each material
## the first time it is drawn, and a whole room at once stops the picture on the screen for
## seconds; here every frame draws only a few materials that are new, so whatever is in front of
## it (the loading screen's gate, the main menu) keeps moving. [method hold] stops the picture,
## [method draw] prepares it, [method release] gives it back.
## Bible: docs/bible/technical-architecture.md#signals-and-scenes

## A step that took at most this much longer (milliseconds) than the shortest one so far lets the
## next draw one group more; after one more than [constant SLOW_MS] longer they start from one
## again. The shortest is what a frame costs this machine anyway, with nothing new in it. The
## steps grow slowly because one slow material can stand among many quick ones.
const FAST_MS: float = 6.0
const SLOW_MS: float = 24.0
## The most groups in one step: more could all turn out slow together.
const MOST: int = 3

var _viewport: SubViewport = null
var _mode: SubViewport.UpdateMode = SubViewport.UPDATE_WHEN_VISIBLE


## Stops [param viewport] until it is drawn in steps and released.
static func hold(viewport: SubViewport) -> StepDrawing:
	var made := StepDrawing.new()
	made._viewport = viewport
	made._mode = viewport.render_target_update_mode
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return made


## Draws the picture's materials a few a frame, then all of it once, seen or not, and stops it
## again. [param each_step], when given, runs before every step. Returns false when the picture
## was freed or left the tree meanwhile.
func draw(each_step: Callable = Callable()) -> bool:
	if not _is_there():
		return false
	var tree: SceneTree = _viewport.get_tree()
	var groups: Array[Array] = groups_of(_viewport)
	for group: Array in groups:
		_show(group, false)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# The first step has only the sky and the lights, the last one everything.
	var at: int = 0
	var count: int = 0
	var shortest: float = INF
	while true:
		if each_step.is_valid():
			each_step.call()
		var began: int = Time.get_ticks_usec()
		await tree.process_frame
		if not _is_there():
			return false
		for group: Array in groups.slice(at, at + count):
			_show(group, false)
		at += count
		if at >= groups.size():
			break
		var took: float = (Time.get_ticks_usec() - began) / 1000.0
		shortest = minf(shortest, took)
		count = next_count(count, took - shortest)
		for group: Array in groups.slice(at, at + count):
			_show(group, true)
	for group: Array in groups:
		_show(group, true)
	await tree.process_frame
	if not _is_there():
		return false
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return true


## Lets the picture draw as it did before [method hold].
func release() -> void:
	if is_instance_valid(_viewport):
		_viewport.render_target_update_mode = _mode


## How many groups the next step draws, after one of [param count] that took [param over]
## milliseconds longer than the shortest.
static func next_count(count: int, over: float) -> int:
	if count == 0:
		return 1
	if over <= FAST_MS:
		return mini(count + 1, MOST)
	if over > SLOW_MS:
		return 1
	return count


## What [param viewport] draws in 3D, grouped by the materials it wears: one group is prepared
## in one go. Pictures inside other SubViewports are left out.
static func groups_of(viewport: SubViewport) -> Array[Array]:
	var found: Dictionary[String, Array] = {}
	for node: Node in viewport.find_children("*", "GeometryInstance3D", true, false):
		if node.get_viewport() != viewport:
			continue
		var drawn := node as GeometryInstance3D
		var key: String = _look_of(drawn)
		if not found.has(key):
			found[key] = []
		found[key].append(drawn)
	var groups: Array[Array] = []
	groups.assign(found.values())
	return groups


## The kind of [param node] and its materials, as one key.
static func _look_of(node: GeometryInstance3D) -> String:
	var parts: Array = [node.get_class(), _id(node.material_override), _id(node.material_overlay)]
	if node.material_override != null:
		return str(parts)
	if node is MeshInstance3D:
		var shown := node as MeshInstance3D
		for surface: int in shown.get_surface_override_material_count():
			parts.append(_id(shown.get_active_material(surface)))
		return str(parts)
	var mesh: Mesh = null
	if node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
		mesh = (node as MultiMeshInstance3D).multimesh.mesh
	elif node is GPUParticles3D:
		mesh = (node as GPUParticles3D).draw_pass_1
	if mesh != null:
		for surface: int in mesh.get_surface_count():
			parts.append(_id(mesh.surface_get_material(surface)))
	return str(parts)


static func _id(material: Material) -> int:
	return 0 if material == null else material.get_instance_id()


## Draws the nodes of [param group], or leaves them out, without touching the nodes themselves.
static func _show(group: Array, on: bool) -> void:
	for item: Variant in group:
		if not is_instance_valid(item):
			continue
		var node: GeometryInstance3D = item
		RenderingServer.instance_set_layer_mask(node.get_instance(), node.layers if on else 0)


func _is_there() -> bool:
	return is_instance_valid(_viewport) and _viewport.is_inside_tree()
