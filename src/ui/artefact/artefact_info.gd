class_name ArtefactInfo
extends VBoxContainer
## The right-hand column of the artefacts screen: the chosen artefact's name, state and
## description, what it does, its study (progress, or the price and why it cannot start) and
## the places it can be moved to. Emits only; the screen submits the commands.
## Bible: docs/content/m4-core-systems.md section 5 (The artefacts screen)

## EXAMINE was pressed.
signal examine_requested
## STUDY was pressed for [param project].
signal study_requested(project: StringName)
## A place was pressed: an ArtefactRecord place or a room uid.
signal move_requested(place: int)

const _TITLE_SIZE: int = 40
const _HEAD_SIZE: int = 20
const _TEXT_SIZE: int = 24
const _PAD: float = 16.0

var _examine: BigKey = BigKey.new()
var _study: BigKey = BigKey.new()
var _project: StringName = &""
var _places: Array[Button] = []


func _init() -> void:
	add_theme_constant_override(&"separation", 12)
	for key: BigKey in [_examine, _study]:
		key.label_size = 26
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_examine.name = "ExamineKey"
	_examine.text = "ARTEFACT_KEY_EXAMINE"
	_examine.activated.connect(examine_requested.emit)
	_study.name = "StudyKey"
	_study.text = "ARTEFACT_KEY_STUDY"
	_study.activated.connect(func() -> void: study_requested.emit(_project))


## Shows [param record] of [param state].
func show_record(state: GameState, record: ArtefactRecord) -> void:
	_clear()
	var def: ArtefactDef = state.artefact_defs.get(record.artefact)
	_line(StoryText.name_of(record.artefact), _TITLE_SIZE, UiPalette.TEXT)
	var is_fixed: bool = FixedArtefacts.is_fixed(record.uid)
	var place: String = ArtefactText.where(state, record)
	_line(
		place if is_fixed else ArtefactText.state_line(state, record), _HEAD_SIZE, UiPalette.SELECT
	)
	if def != null and not def.description_key.is_empty():
		_line(tr(def.description_key), _TEXT_SIZE, UiPalette.TEXT)
	for effect: String in ArtefactText.effects(def):
		_line(effect, _TEXT_SIZE, UiPalette.GOOD)
	if def != null and def.hazard_chance_pct > 0:
		_line(ArtefactText.hazard_note(def, record), _TEXT_SIZE, UiPalette.WARN)
	var keys := HBoxContainer.new()
	keys.add_theme_constant_override(&"separation", 12)
	add_child(keys)
	keys.add_child(_examine)
	keys.add_child(_study)
	_show_study(state, record)
	if is_fixed:
		_line(tr(&"ARTEFACT_FIXED"), _HEAD_SIZE, UiPalette.TEXT_DIM)
		return
	_line(tr(&"ARTEFACT_HEAD_PLACE"), _HEAD_SIZE, UiPalette.TEXT_DIM)
	for uid: int in ArtefactMoves.places(state):
		_add_place(state, record, uid)


## The EXAMINE key.
func get_examine_key() -> BigKey:
	return _examine


## The STUDY key (hidden when no project studies the artefact).
func get_study_key() -> BigKey:
	return _study


## The places' buttons, in ArtefactMoves.places() order.
func get_place_buttons() -> Array[Button]:
	return _places


## Gives [param button] (in the tree) room left of its words.
static func pad(button: Button) -> void:
	for look: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed"]:
		var box: StyleBox = button.get_theme_stylebox(look).duplicate() as StyleBox
		box.content_margin_left = _PAD
		button.add_theme_stylebox_override(look, box)


## All the words shown, one line each.
func get_text() -> String:
	var lines: PackedStringArray = []
	for label: Node in find_children("*", "Label", true, false):
		lines.append((label as Label).text)
	return "\n".join(lines)


func _show_study(state: GameState, record: ArtefactRecord) -> void:
	var project: ResearchDef = ArtefactText.study_project(state, record.artefact)
	_study.visible = project != null and record.state != ArtefactRecord.ArtefactState.STUDIED
	if project == null:
		return
	_project = project.id
	_study.disabled = not ResearchRules.can_start(state, project.id).is_ok
	_line(ArtefactText.study_line(state, record, project), _HEAD_SIZE, UiPalette.TEXT_DIM)


func _add_place(state: GameState, record: ArtefactRecord, place: int) -> void:
	var button := Button.new()
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.text = ArtefactText.place_line(state, record, place)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 52)
	button.add_theme_font_size_override(&"font_size", _HEAD_SIZE)
	button.disabled = not ArtefactMoves.command(record, place).validate(state).is_ok
	button.pressed.connect(move_requested.emit.bind(place))
	add_child(button)
	pad(button)
	_places.append(button)


func _line(text: String, font_size: int, colour: Color) -> void:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", colour)
	add_child(label)


func _clear() -> void:
	_places.clear()
	for key: BigKey in [_examine, _study]:
		if key.get_parent() != null:
			key.get_parent().remove_child(key)
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for key: BigKey in [_examine, _study]:
		if is_instance_valid(key) and key.get_parent() == null:
			key.free()
