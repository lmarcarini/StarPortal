class_name DebriefDayRow
extends PanelContainer
## One field day on the team report (owner, 2026-12-31): what happened, the check it asked for and
## who rolled it, a bar with the chance they had, and how it went. A quiet day is its name alone.
## Presentation only.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

const EVENT_WIDTH: float = 300.0
const RESULT_WIDTH: float = 300.0
const BAR_HEIGHT: float = 10.0


## Shows field day [param index] (0-based) of a trip, from its page's [param entry].
func show_day(index: int, entry: Dictionary) -> void:
	name = "Day%d" % (index + 1)
	var ink: Color = DebriefDayText.colour(entry)
	add_theme_stylebox_override(&"panel", _box(ink))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 24)
	add_child(row)
	var event: VBoxContainer = _column(row, EVENT_WIDTH)
	var day_name: String = tr(&"RECORD_TRIP_DAY").format({"n": index + 1})
	event.add_child(DebriefParts.label("Number", day_name, 16, UiPalette.TEXT_DIM))
	event.add_child(DebriefParts.label("Event", DebriefDayText.event(entry), 24, UiPalette.TEXT))
	if not DebriefDayText.has_check(entry):
		return
	var check: VBoxContainer = _column(row, 0.0)
	check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	check.add_theme_constant_override(&"separation", 8)
	check.add_child(DebriefParts.label("Check", DebriefDayText.check(entry), 18, UiPalette.TEXT))
	var result: VBoxContainer = _column(row, RESULT_WIDTH)
	if entry.has("chance"):
		var percent: int = type_convert(entry["chance"], TYPE_INT)
		check.add_child(_bar(percent))
		var chance: String = tr(&"DEBRIEF_CHANCE").format({"n": percent})
		result.add_child(_right(DebriefParts.label("Chance", chance, 24, UiPalette.TEXT)))
	result.add_child(_right(DebriefParts.label("Result", DebriefDayText.result(entry), 20, ink)))


static func _column(row: HBoxContainer, width: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = width
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 0)
	row.add_child(column)
	return column


static func _right(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return label


static func _bar(percent: int) -> ColorRect:
	var bar := ColorRect.new()
	bar.name = "Bar"
	bar.color = UiPalette.RULE
	bar.custom_minimum_size.y = BAR_HEIGHT
	var fill := ColorRect.new()
	fill.color = UiPalette.SELECT
	fill.anchor_right = percent / 100.0
	fill.anchor_bottom = 1.0
	bar.add_child(fill)
	return bar


static func _box(edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = UiPalette.PANEL
	box.border_color = edge
	box.border_width_left = 6
	box.set_content_margin_all(12)
	box.content_margin_left = 20
	return box
