class_name DeskStage
extends Control
## The picture of the director's desk: [OfficeDesk3D] in a viewport of its own, drawn only when
## something on it changes ([method wake]), so a still desk costs nothing. It also keeps a small
## soft picture of the desk ([method get_soft]) for the folders to lie on. The 3D scene is made on
## first use.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Frames drawn after a change: the sheets first, then the desk, then its soft picture.
const FRAMES: int = 3
## Size of the soft picture, as a share of the desk's.
const SOFT: float = 0.25
## Most pixels drawn for each pixel of the interface, on a large screen.
const MOST_SCALE: float = 2.0
## Pixels of a sheet's picture for each pixel it is laid out at.
const SHEET_SCALE: float = 2.0
const _BLUR: Shader = preload("res://src/ui/office/desk_blur.gdshader")

var _scene: OfficeDesk3D = null
var _view: SubViewport = null
var _soft: SubViewport = null
var _soft_rect := TextureRect.new()
var _sheets: Array[SubViewport] = []
var _left: int = 0


func _init() -> void:
	name = &"DeskStage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_fit)


func _enter_tree() -> void:
	RenderingServer.frame_post_draw.connect(_on_drawn)


func _exit_tree() -> void:
	RenderingServer.frame_post_draw.disconnect(_on_drawn)


func _draw() -> void:
	if _view != null:
		draw_texture_rect(_view.get_texture(), Rect2(Vector2.ZERO, size), false)


## The 3D desk, made now if it was not yet.
func get_scene() -> OfficeDesk3D:
	if _scene == null:
		_make()
	return _scene


## The viewport the desk is drawn in (ViewWarmUp draws it once while loading).
func get_view() -> SubViewport:
	get_scene()
	return _view


## The soft picture of the desk.
func get_soft() -> Texture2D:
	get_scene()
	return _soft.get_texture()


## Draws the desk again for the next few frames.
func wake() -> void:
	if _scene == null:
		return
	_left = FRAMES
	_set_drawing(true)


## Whether the desk is being drawn again.
func is_awake() -> bool:
	return _left > 0


## Lays [param sheet] ([param sheet_size] pixels) on the sheet of the model called [param page].
func lay_sheet(page: String, sheet: Control, sheet_size: Vector2) -> void:
	var view := SubViewport.new()
	view.name = page
	view.size = Vector2i(sheet_size * SHEET_SCALE)
	view.size_2d_override = Vector2i(sheet_size)
	view.size_2d_override_stretch = true
	view.disable_3d = true
	view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sheet.position = Vector2.ZERO
	sheet.size = sheet_size
	view.add_child(sheet)
	add_child(view)
	_sheets.append(view)
	get_scene().show_page(page, view.get_texture())
	wake()


func _make() -> void:
	_scene = OfficeDesk3D.new()
	_view = SubViewport.new()
	_view.name = &"Desk"
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.gui_disable_input = true
	_view.add_child(_scene)
	add_child(_view)
	_scene.camera.current = true
	_soft = SubViewport.new()
	_soft.name = &"Soft"
	_soft.disable_3d = true
	_soft.gui_disable_input = true
	_soft_rect.texture = _view.get_texture()
	_soft_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_soft_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var blur := ShaderMaterial.new()
	blur.shader = _BLUR
	_soft_rect.material = blur
	_soft.add_child(_soft_rect)
	add_child(_soft)
	_fit()
	wake()
	queue_redraw()


func _fit() -> void:
	if _view == null or size.x < 1.0 or size.y < 1.0:
		return
	var scale_to: float = 1.0
	if is_inside_tree():
		scale_to = clampf(get_viewport().get_screen_transform().get_scale().x, 0.5, MOST_SCALE)
	_view.size = Vector2i(size * scale_to)
	_soft.size = Vector2i(size * SOFT)
	wake()


## Counts the frames left to draw as they are drawn; runs also while the Office is hidden, when
## a section with a view of its own lies on the desk.
func _on_drawn() -> void:
	if _left <= 0:
		return
	_left -= 1
	if _left == 0:
		_set_drawing(false)


func _set_drawing(on: bool) -> void:
	var mode: SubViewport.UpdateMode = (
		SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	)
	for sheet: SubViewport in _sheets:
		sheet.render_target_update_mode = mode
	_view.render_target_update_mode = mode
	_soft.render_target_update_mode = mode
