class_name DebriefSheet
extends VBoxContainer
## The right side of the team report (owner, 2026-12-31): one short screen. From the top: how the
## job went and how the team is; what the leader says; why the job was not done and what it takes
## to go back; a row for each field day with its check and chance (DebriefDayRow); the team, when no
## day tells how they are; and what came home, by name. Everything else waits behind DETAILS
## (DebriefDetails). Presentation only.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

## The player pressed [param find] (TripFinds): show it where it is.
signal find_requested(find: Dictionary)

## Width of the leader's words, at UI scale 1.
const WORDS_WIDTH: float = 700.0

var _debrief: DebriefRules.Debrief = null
var _short: VBoxContainer = VBoxContainer.new()
var _details: DebriefDetails = DebriefDetails.new()


func _init() -> void:
	name = &"DebriefSheet"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_short.name = "Short"
	_short.add_theme_constant_override(&"separation", 18)
	add_child(_short)
	add_child(_details)
	_details.find_requested.connect(find_requested.emit)


## Shows [param debrief] read from [param state], its short screen first.
func show_debrief(debrief: DebriefRules.Debrief, state: GameState) -> void:
	for child: Node in _short.get_children():
		_short.remove_child(child)
		child.queue_free()
	_debrief = debrief
	_short.add_child(_heading(state))
	_add_words()
	_add_why(state)
	_add_days()
	_add_team(state)
	_add_brought(state)
	_details.show_details(debrief, state)
	show_all(false)


## Shows the details in place of the short screen when [param all], and back.
func show_all(all: bool) -> void:
	_short.visible = not all
	_details.visible = all


## True while the details show.
func is_showing_all() -> bool:
	return _details.visible


## The short screen.
func get_short() -> VBoxContainer:
	return _short


## The details.
func get_details() -> DebriefDetails:
	return _details


func _heading(state: GameState) -> VBoxContainer:
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 2)
	var ink: Color = DebriefOutcome.colour(_debrief)
	words.add_child(DebriefParts.label("Outcome", DebriefOutcome.headline(_debrief), 52, ink))
	var parts: PackedStringArray = []
	if _debrief.purpose != ExpeditionState.Purpose.NONE:
		parts.append(ExpeditionText.purpose_name(_debrief.purpose))
	parts.append(AddressBookText.name_of_world(_debrief.world_id, state))
	if _debrief.days > 0 and not DebriefOutcome.is_turned_back(_debrief):
		parts.append(DebriefText.days_line(_debrief.days))
	words.add_child(DebriefParts.label("Subtitle", " · ".join(parts), 20, UiPalette.TEXT_DIM))
	return words


func _add_words() -> void:
	var said: String = DebriefOutcome.words(_debrief)
	if said.is_empty():
		return
	var quote: String = tr(&"DEBRIEF_QUOTE").format({"words": said})
	var label: Label = DebriefParts.wrapped(DebriefParts.label("Words", quote, 20, UiPalette.TEXT))
	label.custom_minimum_size.x = WORDS_WIDTH
	label.add_theme_font_override(&"font", RefText.MONO)
	_short.add_child(label)


func _add_why(state: GameState) -> void:
	var why: String = DebriefOutcome.why(_debrief)
	if why.is_empty():
		return
	_short.add_child(DebriefParts.wrapped(DebriefParts.label("Why", why, 24, UiPalette.TEXT)))
	var needs: String = DebriefOutcome.needs(_debrief, state)
	if not needs.is_empty():
		_short.add_child(
			DebriefParts.wrapped(DebriefParts.label("Needs", needs, 24, UiPalette.WARN))
		)


func _add_days() -> void:
	if _debrief.page == null or DebriefOutcome.is_turned_back(_debrief):
		return
	var column := VBoxContainer.new()
	column.name = "Days"
	column.add_theme_constant_override(&"separation", 8)
	_short.add_child(column)
	for index: int in _debrief.page.days.size():
		var row := DebriefDayRow.new()
		column.add_child(row)
		row.show_day(index, _debrief.page.days[index])


## The faces, unless the job was done and the days already say who was hurt.
func _add_team(state: GameState) -> void:
	var told: bool = _debrief.page != null and not _debrief.page.days.is_empty()
	if told and _debrief.outcome in [DebriefRules.Outcome.SUCCESS, DebriefRules.Outcome.FAILED]:
		return
	var team := DebriefTeam.new()
	_short.add_child(team)
	team.show_team(_debrief, state)


func _add_brought(state: GameState) -> void:
	var brought: Array[Dictionary] = []
	if _debrief.page != null:
		brought = _debrief.page.brought
	var note: String = DebriefFinds.salvage_note(_debrief.page, state)
	if brought.is_empty() and note.is_empty():
		return
	var section := VBoxContainer.new()
	section.add_theme_constant_override(&"separation", 6)
	_short.add_child(section)
	section.add_child(DebriefParts.heading(&"DEBRIEF_SECTION_FOUND"))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 12)
	flow.add_theme_constant_override(&"v_separation", 8)
	section.add_child(flow)
	for find: Dictionary in brought:
		var row := DebriefFindRow.new()
		flow.add_child(row)
		row.show_name(find, _debrief.world_id, state)
		row.pressed.connect(find_requested.emit.bind(find))
	if not note.is_empty():
		section.add_child(
			DebriefParts.wrapped(DebriefParts.label("Note", note, 18, UiPalette.WARN))
		)
