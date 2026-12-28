class_name DocumentRow
extends Button
## One document in the Archive's list, a paper slip in the Documents folder: its kind as an icon
## (and as the tooltip), its title and source, and a "New" mark while it is unread. Pressing the
## row opens the document; the row shows pressed while the reader shows it.
## Bible: game-design.md#core-loop, game-design.md#difficulty-and-accessibility (status by
## shape as well as colour)

## The player pressed this row.
signal chosen(document_id: StringName)

## Height of a row with a one-line title, and what a second line adds.
const HEIGHT: float = 58.0
const TITLE_LINE: float = 20.0
## Ink of the "New" mark.
const UNREAD_COLOR: Color = DeskPaint.INK_RED

var _document_id: StringName = &""
var _def: DocumentDef = null
var _unread: bool = false
var _transcript_title: String = ""
var _transcript_source: String = ""

@onready var _icon: KindIcon = %KindIcon
@onready var _title: Label = %Title
@onready var _source: Label = %Source
@onready var _unread_mark: Label = %UnreadMark


func _ready() -> void:
	_unread_mark.add_theme_color_override(&"font_color", UNREAD_COLOR)
	_source.add_theme_color_override(&"font_color", DeskPaint.INK_DIM)
	RefKeyLook.clear_boxes(self)
	for event: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		event.connect(queue_redraw)
	pressed.connect(func() -> void: chosen.emit(_document_id))
	_title.resized.connect(_fit)
	_show()


func _draw() -> void:
	var slip := Rect2(Vector2(0, 1), size - Vector2(0, 4))
	DeskPaint.sheet(
		self, slip, DeskPaint.SHEET if button_pressed else DeskPaint.SHEET.darkened(0.07)
	)
	var edge: Color = RefPaint.AMBER if button_pressed else Color(DeskPaint.INK, 0.25)
	draw_rect(Rect2(slip.position, Vector2(6, slip.size.y)), edge)
	if has_focus(true):
		draw_rect(slip.grow(-1.0), DeskPaint.INK, false, 2.0)
	elif is_hovered():
		draw_rect(slip, DeskPaint.INK_DIM, false, 2.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_show()


## Shows document [param document_id], described by [param def] (null when no definition is
## loaded), with the unread mark when [param unread].
func setup(document_id: StringName, def: DocumentDef, unread: bool) -> void:
	_document_id = document_id
	_def = def
	_unread = unread
	if is_node_ready():
		_show()


## Shows or hides the unread mark.
func set_unread(unread: bool) -> void:
	_unread = unread
	if is_node_ready():
		_unread_mark.visible = unread


## Returns the id of the document shown.
func get_document_id() -> StringName:
	return _document_id


## True while the unread mark shows.
func is_unread() -> bool:
	return _unread


## Returns the title shown.
func get_title_text() -> String:
	return _title.text


## Shows the transcript [param document_id] titled [param title_text], with [param source_text]
## (when and where the call was) under it.
func setup_transcript(
	document_id: StringName, title_text: String, source_text: String, unread: bool
) -> void:
	_transcript_title = title_text
	_transcript_source = source_text
	setup(document_id, null, unread)


## Returns the second line shown (the source).
func get_source_text() -> String:
	return _source.text


## Makes the row tall enough for a title on two lines.
func _fit() -> void:
	var lines: int = clampi(_title.get_line_count(), 1, _title.max_lines_visible)
	custom_minimum_size.y = HEIGHT + (lines - 1) * TITLE_LINE


func _show() -> void:
	var kind: int = _def.kind if _def != null else DocumentDef.Kind.NOTE
	if not _transcript_title.is_empty():
		kind = DocumentText.TRANSCRIPT_KIND
	_icon.kind = kind
	tooltip_text = tr(DocumentText.kind_key(kind))
	_title.text = DocumentText.title(_def)
	if not _transcript_title.is_empty():
		_title.text = _transcript_title
	_source.text = _transcript_source if _def == null else DocumentText.source_line(_def)
	_source.visible = not _source.text.is_empty()
	_fit()
	_unread_mark.text = tr(&"ARCHIVE_UNREAD")
	_unread_mark.visible = _unread
