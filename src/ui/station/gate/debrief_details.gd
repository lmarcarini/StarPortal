class_name DebriefDetails
extends VBoxContainer
## Everything the team report leaves off its first screen (owner, 2026-12-31), behind DETAILS: the
## purpose, world and team number with the days, dates and purpose stamp; the Drone's photo of the
## world beside the story of each field day; what came back, each thing with where it is now
## (DebriefFindRow), the mission's other results and the world report fields the members added; and
## the team, with how each came home (DebriefTeam). Presentation only.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

## The player pressed the row of [param find] (TripFinds): show it where it is.
signal find_requested(find: Dictionary)

## Rows side by side in what came back.
const FIND_COLUMNS: int = 2

var _debrief: DebriefRules.Debrief = null


func _init() -> void:
	name = &"DebriefDetails"
	add_theme_constant_override(&"separation", 16)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Shows [param debrief] read from [param state].
func show_details(debrief: DebriefRules.Debrief, state: GameState) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_debrief = debrief
	add_child(_trip_row(state))
	add_child(_days_row())
	add_child(_found_section(state))
	add_child(DebriefParts.heading(&"DEBRIEF_SECTION_TEAM"))
	var team := DebriefTeam.new()
	add_child(team)
	team.show_team(debrief, state)


func _trip_row(state: GameState) -> HBoxContainer:
	var row := HBoxContainer.new()
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", 2)
	row.add_child(words)
	var world_name: String = AddressBookText.name_of_world(_debrief.world_id, state)
	words.add_child(
		DebriefParts.label("Trip", DebriefText.trip_line(_debrief, world_name), 24, UiPalette.TEXT)
	)
	words.add_child(
		DebriefParts.label("Time", DebriefText.time_line(_debrief), 18, UiPalette.TEXT_DIM)
	)
	if _debrief.purpose != ExpeditionState.Purpose.NONE:
		var stamp := PurposeStamp.new()
		stamp.name = "Stamp"
		stamp.purpose = _debrief.purpose
		stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(stamp)
	return row


func _days_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 20)
	var thumb := WorldThumb.new()
	thumb.custom_minimum_size = Vector2(220, 124)
	thumb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(thumb)
	thumb.show_world(_debrief.world_id)
	var column := VBoxContainer.new()
	column.name = "Days"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 4)
	row.add_child(column)
	column.add_child(DebriefParts.heading(&"DEBRIEF_SECTION_DAYS"))
	var days: Array[Dictionary] = []
	if _debrief.page != null:
		days = _debrief.page.days
	if days.is_empty():
		column.add_child(DebriefParts.label("", tr(&"DEBRIEF_NO_DAYS"), 18, UiPalette.TEXT_DIM))
	for index: int in days.size():
		column.add_child(_day_line(index, days[index]))
	return row


func _day_line(index: int, entry: Dictionary) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.name = "Day%d" % (index + 1)
	line.add_theme_constant_override(&"separation", 12)
	var day_name: String = tr(&"RECORD_TRIP_DAY").format({"n": index + 1})
	var number: Label = DebriefParts.label("", day_name, 18, UiPalette.TEXT_DIM)
	number.custom_minimum_size.x = 56
	line.add_child(number)
	var outcome: String = str(entry.get("outcome", ""))
	var ink: Color = UiPalette.TEXT
	if outcome == "finding":
		ink = UiPalette.GOOD
	elif outcome != TripPages.QUIET and not str(entry.get("event_id", "")).is_empty():
		ink = UiPalette.WARN
	var text: Label = DebriefParts.wrapped(
		DebriefParts.label("Text", TripPageText.day(entry), 18, ink)
	)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	return line


func _found_section(state: GameState) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.name = "Found"
	section.add_theme_constant_override(&"separation", 6)
	section.add_child(DebriefParts.heading(&"DEBRIEF_SECTION_FOUND"))
	var brought: Array[Dictionary] = _brought()
	if not brought.is_empty():
		section.add_child(_find_rows(brought, state))
	var note: String = DebriefFinds.salvage_note(_debrief.page, state)
	if not note.is_empty():
		section.add_child(
			DebriefParts.wrapped(DebriefParts.label("Note", note, 18, UiPalette.WARN))
		)
	var chips := HFlowContainer.new()
	chips.name = "Findings"
	chips.add_theme_constant_override(&"h_separation", 22)
	chips.add_theme_constant_override(&"v_separation", 6)
	section.add_child(chips)
	for id: StringName in _debrief.findings:
		if brought.is_empty() or not id in DebriefFinds.COVERED:
			chips.add_child(_chip(id, DebriefText.finding(id)))
	if brought.is_empty() and _debrief.specimens > 0:
		chips.add_child(_chip(&"specimen", DebriefText.specimens(_debrief.specimens)))
	var fields: PackedStringArray = DebriefText.added_by_role(_debrief.page)
	if not fields.is_empty():
		var text: String = "%s: %s" % [tr(&"DEBRIEF_ADDED"), " · ".join(fields)]
		section.add_child(
			DebriefParts.wrapped(DebriefParts.label("Added", text, 18, UiPalette.TEXT))
		)
	if chips.get_child_count() == 0 and fields.is_empty() and brought.is_empty():
		section.add_child(
			DebriefParts.label("Added", tr(&"DEBRIEF_NOTHING"), 18, UiPalette.TEXT_DIM)
		)
	return section


## Everything the trip brought home; empty without a page or on one saved before finds were kept.
func _brought() -> Array[Dictionary]:
	if _debrief.page == null:
		return []
	return _debrief.page.brought


func _find_rows(brought: Array[Dictionary], state: GameState) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "Brought"
	grid.columns = FIND_COLUMNS
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 6)
	for find: Dictionary in brought:
		var row := DebriefFindRow.new()
		grid.add_child(row)
		row.show_find(find, _debrief.world_id, state)
		row.pressed.connect(find_requested.emit.bind(find))
	return grid


func _chip(id: StringName, text: String) -> HBoxContainer:
	var chip := HBoxContainer.new()
	chip.name = "Found_" + String(id)
	chip.add_theme_constant_override(&"separation", 8)
	chip.add_child(DebriefParts.glyph(id, UiPalette.SELECT, 26.0))
	chip.add_child(DebriefParts.label("Text", text, 20, UiPalette.TEXT))
	return chip
