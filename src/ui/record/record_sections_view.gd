class_name RecordSectionsView
extends VBoxContainer
## The field notes of a location's folder (M18-05, RecordFolderText.notes), typed on the page:
## each group's tracked caption ("TERRAIN"), then its rows as typewriter lines ("Terrain: flat"),
## each line's hover its source and date when known. No knowledge icons and no folding. Draws
## only.
## Bible: docs/content/m18-simple-record.md section 3

var _rows: PackedStringArray = []
var _titles: PackedStringArray = []


func _init() -> void:
	add_theme_constant_override(&"separation", 4)


## Shows [param sections], replacing what was shown.
func show_sections(sections: Array[RecordText.Section]) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_rows = []
	_titles = []
	for index: int in sections.size():
		var section: RecordText.Section = sections[index]
		_titles.append(section.title)
		var title: Label = RecordFolderLook.caption(&"")
		title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		title.text = section.title
		if index > 0:
			title.custom_minimum_size.y = 30
			title.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		add_child(title)
		for row: RecordText.Row in section.rows:
			_add_row(row)


## The section titles shown, in order.
func get_section_titles() -> PackedStringArray:
	return _titles


## Every row shown as "label | value | note", in order.
func get_rows_text() -> PackedStringArray:
	return _rows


func _add_row(row: RecordText.Row) -> void:
	var line: Label = RecordFolderLook.label(RefText.MONO, 17, DeskPaint.INK)
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.text = _line_text(row)
	line.tooltip_text = row.note
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(line)
	_rows.append("%s | %s | %s" % [row.label, row.value, row.note])


func _line_text(row: RecordText.Row) -> String:
	if row.label.is_empty() or row.value.is_empty():
		return row.label + row.value
	return "%s: %s" % [row.label, row.value]
