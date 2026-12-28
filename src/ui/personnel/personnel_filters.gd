class_name PersonnelFilters
extends HBoxContainer
## The keys over the Personnel list that keep only some of it: everyone, those with no post, or
## one role, each with how many there are. A key with nobody is not shown.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Another key was chosen.
signal picked

const ALL: StringName = &"all"
const NO_POST: StringName = &"no_post"
## The keys, left to right.
const KEYS: Array[StringName] = [
	ALL,
	NO_POST,
	StartingStaff.SCIENTIST,
	StartingStaff.ENGINEER,
	StartingStaff.SOLDIER,
	StartingStaff.ANALYST,
	StartingStaff.MEDIC,
]

## The key chosen.
var current: StringName = ALL:
	set(value):
		current = value
		for key: StringName in _buttons:
			_buttons[key].set_pressed_no_signal(key == current)

var _buttons: Dictionary[StringName, Button] = {}


func _init() -> void:
	add_theme_constant_override(&"separation", 8)
	var group := ButtonGroup.new()
	for key: StringName in KEYS:
		var button := Button.new()
		button.theme_type_variation = DeskTheme.CHIP
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(_on_pressed.bind(key))
		add_child(button)
		_buttons[key] = button
	current = ALL


## Counts [param people] of [param state]; a chosen key with nobody left goes back to everyone.
func count_people(state: GameState, people: Array[PersonState]) -> void:
	var counts: Dictionary[StringName, int] = {ALL: people.size()}
	for person: PersonState in people:
		counts[person.role] = counts.get(person.role, 0) + 1
		if PersonnelText.has_no_post(state, person):
			counts[NO_POST] = counts.get(NO_POST, 0) + 1
	_show_counts(counts)


## Counts [param candidates], who have no post to speak of.
func count_candidates(candidates: Array[CandidateState]) -> void:
	var counts: Dictionary[StringName, int] = {ALL: candidates.size()}
	for candidate: CandidateState in candidates:
		counts[candidate.role] = counts.get(candidate.role, 0) + 1
	_show_counts(counts)


## Those of [param people] the chosen key keeps.
func keep_people(state: GameState, people: Array[PersonState]) -> Array[PersonState]:
	return people.filter(
		func(person: PersonState) -> bool:
			if current == NO_POST:
				return PersonnelText.has_no_post(state, person)
			return current == ALL or person.role == current
	)


## Those of [param candidates] the chosen key keeps.
func keep_candidates(candidates: Array[CandidateState]) -> Array[CandidateState]:
	return candidates.filter(
		func(candidate: CandidateState) -> bool: return current == ALL or candidate.role == current
	)


## The button of [param key].
func get_button(key: StringName) -> Button:
	return _buttons[key]


func _show_counts(counts: Dictionary[StringName, int]) -> void:
	for key: StringName in KEYS:
		var count: int = counts.get(key, 0)
		_buttons[key].visible = key == ALL or count > 0
		_buttons[key].text = "%s %d" % [_word(key), count]
	if counts.get(current, 0) == 0:
		current = ALL


func _word(key: StringName) -> String:
	match key:
		ALL:
			return tr(&"STAFF_FILTER_ALL")
		NO_POST:
			return tr(&"STAFF_UNASSIGNED")
	return tr(StringName("STAFF_FILTER_" + String(key).trim_prefix("role_").to_upper()))


func _on_pressed(key: StringName) -> void:
	current = key
	picked.emit()
