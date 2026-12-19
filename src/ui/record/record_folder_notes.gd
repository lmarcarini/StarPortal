class_name RecordFolderNotes
extends VBoxContainer
## The right page of a location's folder (docs/content/m18-simple-record.md section 3): POINTS
## OF INTEREST, each with a pin, then a rule and FIELD NOTES (RecordSectionsView), then the
## teams' ground photos. Reads state only.
## Bible: docs/content/m18-simple-record.md section 3

## Side of a point's pin.
const PIN: float = 18.0

var _points: VBoxContainer = VBoxContainer.new()
var _notes: RecordSectionsView = RecordSectionsView.new()
var _ground_photos: GroundPhotoStrip = GroundPhotoStrip.new()
var _shown: PackedStringArray = []


func _init() -> void:
	add_theme_constant_override(&"separation", 10)
	add_child(RecordFolderLook.label(RefText.LABEL, 22, DeskPaint.INK, 4))
	(get_child(0) as Label).text = &"RECORD_POINTS_OF_INTEREST"
	_points.add_theme_constant_override(&"separation", 6)
	add_child(_points)
	add_child(RecordFolderLook.rule())
	var heading: Label = RecordFolderLook.label(RefText.LABEL, 22, DeskPaint.INK, 4)
	heading.text = &"RECORD_FIELD_NOTES"
	add_child(heading)
	add_child(_notes)
	add_child(_ground_photos)


## Shows the page of [param world_id] from [param state].
func show_world(state: GameState, world_id: StringName) -> void:
	_shown = RecordFolderText.points_of_interest(state, world_id)
	for child: Node in _points.get_children():
		_points.remove_child(child)
		child.queue_free()
	if _shown.is_empty():
		_points.add_child(_line(tr(&"RECORD_POINTS_NONE"), false))
	for point: String in _shown:
		_points.add_child(_line(point, true))
	_notes.show_sections(RecordFolderText.notes(state, world_id))
	_ground_photos.show_world(state, world_id)


## Empties the page.
func clear() -> void:
	_shown = []
	_notes.show_sections([])
	_ground_photos.visible = false


## The points of interest shown.
func get_points() -> PackedStringArray:
	return _shown


## The field notes.
func get_notes() -> RecordSectionsView:
	return _notes


func _line(text: String, pinned: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var pin := Control.new()
	pin.custom_minimum_size = Vector2(PIN, PIN)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if pinned:
		pin.draw.connect(
			func() -> void: RefIcons.draw(pin, &"pin", Rect2(Vector2.ZERO, pin.size), DeskPaint.INK)
		)
	row.add_child(pin)
	var label: Label = RecordFolderLook.label(RefText.MONO, 17, DeskPaint.INK)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = text
	row.add_child(label)
	return row
