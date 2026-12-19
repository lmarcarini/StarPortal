class_name RecordSectionsView
extends VBoxContainer
## The sections of a location record (RecordText) as the panel shows them: each title, then its
## rows in a grid of field, value (an address as drawn glyphs) and knowledge icon (KnowledgeIcon,
## its hover the knowledge and source); a Confirmed threat's reasons under its row. A profession's
## section is a button with its one-line summary ("Scientist findings · 3 of 14 known") and its
## rows stay folded until it is pressed; what is open stays open while the panel lives (noise
## audit, 2026-12-12). Draws only.
## Bible: docs/content/location-record.md section 5 (the record)

const _SECTION_SIZE: int = 18
const _NOTE_SIZE: int = 13
const _VALUE_WIDTH: float = 200.0
const _LABEL_WIDTH: float = 150.0
const _STRIP_SCENE: PackedScene = preload("res://src/ui/gate_room/address_strip.tscn")

var _rows: PackedStringArray = []
var _titles: PackedStringArray = []
## Titles of the folding sections the player has opened.
var _open: Dictionary[String, bool] = {}
var _grids: Dictionary[String, GridContainer] = {}
var _buttons: Dictionary[String, Button] = {}


func _init() -> void:
	add_theme_constant_override(&"separation", 6)


## Shows [param sections], replacing what was shown.
func show_sections(sections: Array[RecordText.Section]) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_rows = []
	_titles = []
	_grids.clear()
	_buttons.clear()
	for section: RecordText.Section in sections:
		_titles.append(section.title)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override(&"h_separation", 12)
		for row: RecordText.Row in section.rows:
			_add_row(grid, row)
		add_child(_title_of(section))
		add_child(grid)
		_grids[section.title] = grid
		grid.visible = not section.folds or _open.get(section.title, false)


## The section titles shown, in order.
func get_section_titles() -> PackedStringArray:
	return _titles


## Every row shown as "label | value | note", in order, folded or not (a reasons line as
## "  | reasons |").
func get_rows_text() -> PackedStringArray:
	return _rows


## The button of the folding section titled [param title]; null for none.
func get_fold_button(title: String) -> Button:
	return _buttons.get(title, null)


## True while the section titled [param title] hides its rows.
func is_folded(title: String) -> bool:
	return _grids.has(title) and not _grids[title].visible


## Opens or folds the section titled [param title].
func toggle(title: String) -> void:
	if not _buttons.has(title):
		return
	_open[title] = not _open.get(title, false)
	_grids[title].visible = _open[title]
	var summary: String = _buttons[title].get_meta(&"summary")
	_buttons[title].text = _fold_text(title, summary)


func _title_of(section: RecordText.Section) -> Control:
	if not section.folds:
		var label := _label(section.title)
		label.add_theme_font_size_override(&"font_size", _SECTION_SIZE)
		label.add_theme_color_override(&"font_color", RefPaint.AMBER)
		return label
	var button := Button.new()
	button.flat = true
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.add_theme_font_size_override(&"font_size", _SECTION_SIZE)
	button.add_theme_color_override(&"font_color", RefPaint.AMBER)
	button.set_meta(&"summary", section.summary)
	button.text = _fold_text(section.title, section.summary)
	var title: String = section.title
	button.pressed.connect(func() -> void: toggle(title))
	_buttons[section.title] = button
	return button


func _fold_text(title: String, summary: String) -> String:
	var mark: String = "−" if _open.get(title, false) else "+"
	return "%s %s · %s" % [mark, title, summary]


func _add_row(grid: GridContainer, row: RecordText.Row) -> void:
	var label := _label(row.label)
	label.custom_minimum_size.x = _LABEL_WIDTH
	grid.add_child(label)
	grid.add_child(_value_of(row))
	var icon := KnowledgeIcon.new()
	icon.show_knowledge(row.knowledge, row.note)
	if row.knowledge == WorldReport.Confidence.NONE:
		icon.modulate = Color(1, 1, 1, 0)
	grid.add_child(icon)
	_rows.append("%s | %s | %s" % [row.label, row.value, row.note])
	if row.reasons.is_empty():
		return
	grid.add_child(_label(""))
	var reasons := _label(row.reasons)
	reasons.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reasons.custom_minimum_size.x = _VALUE_WIDTH
	reasons.add_theme_font_size_override(&"font_size", _NOTE_SIZE)
	grid.add_child(reasons)
	grid.add_child(_label(""))
	_rows.append("  | %s | " % row.reasons)


## The value cell of [param row]: its address as drawn glyphs, or its text.
func _value_of(row: RecordText.Row) -> Control:
	if row.address != null:
		var strip: AddressStrip = _STRIP_SCENE.instantiate() as AddressStrip
		strip.icon_size = 24
		strip.setup(row.address)
		return strip
	var value := _label(row.value)
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value.custom_minimum_size.x = _VALUE_WIDTH
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return value


func _label(text: String) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	return label
