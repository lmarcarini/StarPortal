class_name DebriefSheet
extends VBoxContainer
## The right side of the team report (owner request 2026-12-10): what the trip did, readable at a
## glance. From the top: the outcome banner (icon, title in the outcome's colour, what it means,
## the purpose, world and team number, the days and dates, the purpose stamp); the Drone's photo of
## the world beside the field days, one line each; what came back (a row for each thing brought
## home, saying what it is and where it is now, DebriefFindRow; then the mission's other results and
## the world report fields the members added); the team (face, name, role,
## and how each came home). Presentation only.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

## The player pressed the row of [param find] (TripFinds): show it where it is.
signal find_requested(find: Dictionary)

## Rows side by side in what came back.
const FIND_COLUMNS: int = 2
## Width of the text columns, at UI scale 1.
const TEXT_WIDTH: float = 560.0
## Face tile size.
const FACE_SIZE := Vector2(72, 84)

var _debrief: DebriefRules.Debrief = null


func _init() -> void:
	name = &"DebriefSheet"
	add_theme_constant_override(&"separation", 16)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Shows [param debrief] read from [param state].
func show_debrief(debrief: DebriefRules.Debrief, state: GameState) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_debrief = debrief
	add_child(_banner(state))
	add_child(_days_row())
	add_child(_found_section(state))
	add_child(_team_section(state))


## The label named [param node_name] under the sheet, or null (tests).
func get_text_of(node_name: String) -> String:
	var label: Label = find_child(node_name, true, false) as Label
	return "" if label == null else label.text


func _banner(state: GameState) -> Control:
	var panel := PanelContainer.new()
	panel.name = "Banner"
	var box := StyleBoxFlat.new()
	box.bg_color = UiPalette.PANEL
	box.border_color = DebriefText.colour(_debrief)
	box.border_width_left = 6
	box.set_content_margin_all(14)
	box.content_margin_left = 20
	panel.add_theme_stylebox_override(&"panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	panel.add_child(row)
	row.add_child(_glyph(DebriefText.icon(_debrief), DebriefText.colour(_debrief), 44.0))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", 2)
	row.add_child(words)
	var world_name: String = AddressBookText.name_of_world(_debrief.world_id, state)
	words.add_child(
		_label("Outcome", DebriefText.title(_debrief), 40, DebriefText.colour(_debrief))
	)
	words.add_child(_wrapped(_label("Verdict", DebriefText.verdict(_debrief), 18, UiPalette.TEXT)))
	words.add_child(_label("Trip", DebriefText.trip_line(_debrief, world_name), 20, UiPalette.TEXT))
	words.add_child(_label("Time", DebriefText.time_line(_debrief), 18, UiPalette.TEXT_DIM))
	if _debrief.purpose != ExpeditionState.Purpose.NONE:
		var stamp := PurposeStamp.new()
		stamp.name = "Stamp"
		stamp.purpose = _debrief.purpose
		stamp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(stamp)
	return panel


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
	column.add_child(_heading(&"DEBRIEF_SECTION_DAYS"))
	var days: Array[Dictionary] = []
	if _debrief.page != null:
		days = _debrief.page.days
	if days.is_empty():
		column.add_child(_label("", tr(&"DEBRIEF_NO_DAYS"), 18, UiPalette.TEXT_DIM))
	for index: int in days.size():
		column.add_child(_day_line(index, days[index]))
	return row


func _day_line(index: int, entry: Dictionary) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.name = "Day%d" % (index + 1)
	line.add_theme_constant_override(&"separation", 12)
	var day_name: String = tr(&"RECORD_TRIP_DAY").format({"n": index + 1})
	var number: Label = _label("", day_name, 18, UiPalette.TEXT_DIM)
	number.custom_minimum_size.x = 56
	line.add_child(number)
	var outcome: String = str(entry.get("outcome", ""))
	var ink: Color = UiPalette.TEXT
	if outcome == "finding":
		ink = UiPalette.GOOD
	elif outcome != TripPages.QUIET and not str(entry.get("event_id", "")).is_empty():
		ink = UiPalette.WARN
	var text: Label = _wrapped(_label("Text", TripPageText.day(entry), 18, ink))
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	return line


func _found_section(state: GameState) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.name = "Found"
	section.add_theme_constant_override(&"separation", 6)
	section.add_child(_heading(&"DEBRIEF_SECTION_FOUND"))
	var brought: Array[Dictionary] = _brought()
	if not brought.is_empty():
		section.add_child(_find_rows(brought, state))
	var note: String = DebriefFinds.salvage_note(_debrief.page, state)
	if not note.is_empty():
		section.add_child(_wrapped(_label("Note", note, 18, UiPalette.WARN)))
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
		section.add_child(_wrapped(_label("Added", text, 18, UiPalette.TEXT)))
	if chips.get_child_count() == 0 and fields.is_empty() and brought.is_empty():
		section.add_child(_label("Added", tr(&"DEBRIEF_NOTHING"), 18, UiPalette.TEXT_DIM))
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


func _team_section(state: GameState) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override(&"separation", 6)
	section.add_child(_heading(&"DEBRIEF_SECTION_TEAM"))
	var row := HFlowContainer.new()
	row.name = "Faces"
	row.add_theme_constant_override(&"h_separation", 24)
	row.add_theme_constant_override(&"v_separation", 10)
	section.add_child(row)
	for member: Dictionary in _members():
		var person: PersonState = state.staff.find_person(StringName(str(member["id"])))
		row.add_child(_member_card(member, person))
	return section


## The members: the page's people (leader first) when there is a page, else the debrief's.
func _members() -> Array[Dictionary]:
	var members: Array[Dictionary] = []
	if _debrief.page != null and not _debrief.page.people.is_empty():
		members.assign(_debrief.page.people)
		return members
	for person: PersonState in _debrief.people:
		members.append({"id": String(person.id), "name": person.name, "role": String(person.role)})
	return members


func _member_card(member: Dictionary, person: PersonState) -> HBoxContainer:
	var card := HBoxContainer.new()
	card.add_theme_constant_override(&"separation", 10)
	var face := FaceTile.new()
	face.custom_minimum_size = FACE_SIZE
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.add_child(face)
	face.show_person(person)
	var person_id: String = str(member.get("id", ""))
	var leader: bool = str(member.get("name", "")) == _debrief.leader
	if leader:
		face.name = "Leader"
		var tab := LeaderTab.new()
		tab.name = "LeaderTab"
		tab.position = Vector2(0, FACE_SIZE.y + 2)
		tab.size = Vector2(FACE_SIZE.x, 12)
		face.add_child(tab)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	card.add_child(words)
	words.add_child(_label("Name", str(member.get("name", "")), 20, UiPalette.TEXT))
	var role: StringName = StringName(str(member.get("role", "")))
	words.add_child(_label("Role", DebriefText.role_line(role, leader), 16, UiPalette.TEXT_DIM))
	var status: Label = _label(
		"Status",
		DebriefText.status(_debrief, person_id, person),
		16,
		DebriefText.status_colour(_debrief, person_id, person)
	)
	words.add_child(status)
	return card


func _heading(key: StringName) -> Label:
	var heading: Label = _label("", tr(key), 15, UiPalette.TEXT_DIM)
	heading.add_theme_constant_override(&"outline_size", 0)
	return heading


func _chip(id: StringName, text: String) -> HBoxContainer:
	var chip := HBoxContainer.new()
	chip.name = "Found_" + String(id)
	chip.add_theme_constant_override(&"separation", 8)
	chip.add_child(_glyph(id, UiPalette.SELECT, 26.0))
	chip.add_child(_label("Text", text, 20, UiPalette.TEXT))
	return chip


func _glyph(id: StringName, ink: Color, side: float) -> Control:
	var glyph := Control.new()
	glyph.custom_minimum_size = Vector2(side, side)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.draw.connect(
		func() -> void: RefIcons.draw(glyph, id, Rect2(Vector2.ZERO, glyph.size), ink)
	)
	return glyph


func _label(node_name: String, text: String, px: int, ink: Color) -> Label:
	var label := Label.new()
	if not node_name.is_empty():
		label.name = node_name
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	var face: Font = RefText.LABEL if px >= 20 else RefText.LABEL_MEDIUM
	label.add_theme_font_override(&"font", face)
	label.add_theme_font_size_override(&"font_size", px)
	label.add_theme_color_override(&"font_color", ink)
	return label


## [param label], wrapping at the text width.
static func _wrapped(label: Label) -> Label:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = TEXT_WIDTH
	return label
