class_name FieldReports
extends Control
## The field reports on the Office desk (owner, 2026-12-16): a FIELD REPORTS tag and one
## [ReportFolder] per recently changed known world, side by side. Before any world is known
## the spot is an empty dashed outline. A folder asks for its world's record.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## A folder asked for [param world_id]'s record.
signal record_requested(world_id: StringName)

## Folder size and gap, in pixels.
const FOLDER: Vector2 = Vector2(140, 330)
const GAP: float = 14.0
## Top of the folders (below the tag).
const TOP: float = 52.0

var _folders: Array[ReportFolder] = []
var _shown: Array[StringName] = []


func _init() -> void:
	name = &"FieldReports"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows the recent worlds of [param state].
func show_state(state: GameState) -> void:
	var worlds: Array[StringName] = FieldReportRules.recent_worlds(state)
	if worlds != _shown:
		_shown = worlds
		_rebuild()
	for i: int in _folders.size():
		_folders[i].show_world(state, worlds[i])
	queue_redraw()


## The folders shown, left to right.
func get_folders() -> Array[ReportFolder]:
	return _folders.duplicate()


func _rebuild() -> void:
	for folder: ReportFolder in _folders:
		folder.queue_free()
	_folders.clear()
	for i: int in _shown.size():
		var folder: ReportFolder = ReportFolder.new()
		folder.position = Vector2(i * (FOLDER.x + GAP), TOP)
		folder.size = FOLDER
		var world: StringName = _shown[i]
		folder.pressed.connect(func() -> void: record_requested.emit(world))
		add_child(folder)
		_folders.append(folder)


func _draw() -> void:
	var words: String = tr(&"DESK_FIELD_REPORTS")
	var style: RefText = RefText.make(RefText.LABEL, 22, DeskPaint.INK, 3.0)
	var wide: float = maxf(200.0, style.width(words) + 36.0)
	var tag: Rect2 = Rect2((size.x - wide) * 0.5, 0, wide, 36)
	DeskPaint.sheet(self, tag)
	style.draw(self, tag.get_center() + Vector2(0, 2), words, "mm")
	if not _shown.is_empty():
		return
	var outline: Rect2 = Rect2(0, TOP, size.x, FOLDER.y)
	var ink: Color = Color(1, 1, 1, 0.25)
	var corners: PackedVector2Array = [
		outline.position,
		Vector2(outline.end.x, outline.position.y),
		outline.end,
		Vector2(outline.position.x, outline.end.y),
	]
	for i: int in corners.size():
		draw_dashed_line(corners[i], corners[(i + 1) % corners.size()], ink, 2.0, 10.0)
