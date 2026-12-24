class_name DroneManualSheet
extends Control
## The Drone's manual beside its photo (owner, 2026-12-24), so the player can compare the words
## with the picture: a paper sheet on the left of the Drone's summary, opened by a small key on
## the summary's card. The key shows only once the Archive holds the manual (DroneAdvice).
## It opens at the part on reading the picture, and that marks the document read, as reading it in
## the Office does.
## Bible: docs/content/location-record.md section 4 (Step 2)

## The sheet's width, and its gap from the screen's edges.
const WIDTH: float = 540.0
const MARGIN: float = 64.0

const _READER: PackedScene = preload("res://src/ui/archive/document_reader.tscn")

var _simulation: Simulation = null
var _key := Button.new()
var _reader: DocumentReader = _READER.instantiate() as DocumentReader


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_key.text = &"DRONE_MANUAL_KEY"
	_key.visible = false
	_key.pressed.connect(_toggle)
	_reader.theme = DeskTheme.paper()
	_reader.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_reader.offset_left = MARGIN
	_reader.offset_top = MARGIN
	_reader.offset_right = MARGIN + WIDTH
	_reader.offset_bottom = -MARGIN
	_reader.close_pressed.connect(close)
	add_child(_reader)


func _ready() -> void:
	_reader.set_secondary(true)


## Offers the manual of [param simulation]'s Archive: the key shows when it is there. The sheet
## starts closed.
func offer(simulation: Simulation) -> void:
	_simulation = simulation
	visible = false
	_key.visible = simulation != null and simulation.state.archive.has_document(DroneAdvice.MANUAL)


## Closes the sheet and gives focus back to its key; returns false when it was closed already.
func close() -> bool:
	if not visible:
		return false
	visible = false
	if _key.is_visible_in_tree():
		_key.grab_focus()
	return true


## True while the sheet shows.
func is_open() -> bool:
	return visible


## Returns the key that opens and closes the sheet; the Drone's summary card holds it.
func get_key() -> Button:
	return _key


## Returns the reader on the sheet.
func get_reader() -> DocumentReader:
	return _reader


func _toggle() -> void:
	if not close():
		_open()


func _open() -> void:
	var archive: ArchiveState = _simulation.state.archive
	var def: DocumentDef = Registry.get_def(DroneAdvice.MANUAL) as DocumentDef
	var tick: int = archive.received_tick.get(DroneAdvice.MANUAL, 0)
	_reader.show_document(DroneAdvice.MANUAL, def, tick)
	if not archive.is_read(DroneAdvice.MANUAL):
		_simulation.submit(MarkDocumentReadCommand.create(DroneAdvice.MANUAL))
	visible = true
	_reader.get_default_focus().grab_focus()
	_show_reading_part()


## Scrolls to the manual's last part, how to read the picture: what the player opened it for
## here. Its length is known only once the sheet has been laid out.
func _show_reading_part() -> void:
	for _frame: int in 2:
		await get_tree().process_frame
	var pane: ScrollPane = _reader.get_scroll()
	pane.scroll_vertical = pane.max_scroll()
