class_name SavedTeamKey
extends Control
## The mission sheet's SAVE TEAM key and the left-out line beside it (card #587,
## docs/content/m9-expeditions-first.md section 10). A small paper key with the paper tag:
## SAVE TEAM (disabled with nobody picked), SAVED (active, disabled) when the draft equals a
## saved team, UPDATE TEAM when its leader already leads a different saved team, and disabled
## with "Five teams saved: forget one first" when five are saved and the leader leads none. After
## a load that left people out, one or two lines of small red ink name them (past three names,
## "+N more") until the draft changes. Pressing the key only asks: the sheet submits
## SaveTeamCommand.
## Bible: docs/content/m9-expeditions-first.md section 10

## The key was pressed (it was ready to save or update).
signal save_pressed

## Most names the left-out line gives before "+N more".
const MAX_NAMES: int = 3
const _KEY_SIZE: Vector2 = Vector2(84, 44)
const _RED: Color = Color8(170, 36, 28)

var _key: IconKey = IconKey.new()
var _line: Label = Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key.name = "Save"
	_key.icon_id = &"save_team"
	_key.look = IconKey.Look.PAPER
	_key.label_size = 11
	_key.pressed.connect(save_pressed.emit)
	add_child(_key)
	_key.custom_minimum_size = _KEY_SIZE
	_key.size = _KEY_SIZE
	_line.name = "LeftOut"
	_line.position = Vector2(_KEY_SIZE.x + 8.0, 0.0)
	_line.size = Vector2(150, 44)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.clip_text = true
	_line.max_lines_visible = 2
	_line.add_theme_font_size_override(&"font_size", 12)
	_line.add_theme_color_override(&"font_color", _RED)
	add_child(_line)


## Shows the key's state for [param pick] in [param state]; clears the left-out line.
func show_pick(state: GameState, pick: TeamPick) -> void:
	_line.text = ""
	var saved: SavedTeam = SavedTeamRules.find(state, pick.leader_id)
	if pick.leader_id.is_empty():
		_show(IconKey.KeyState.UNAVAILABLE, "SAVED_TEAM_SAVE", "SAVED_TEAM_SAVE_HELP")
	elif saved != null and SavedTeamRules.equals(saved, pick):
		_show(IconKey.KeyState.ACTIVE, "SAVED_TEAM_SAVED", "SAVED_TEAM_SAVED_HELP")
		_key.disabled = true
	elif saved != null:
		_show(IconKey.KeyState.READY, "SAVED_TEAM_UPDATE", "SAVED_TEAM_UPDATE_HELP")
	elif SavedTeamRules.save_error(state, pick) == SavedTeamRules.SAVED_TEAMS_FULL:
		_show(IconKey.KeyState.UNAVAILABLE, "SAVED_TEAM_SAVE", "SAVED_TEAM_FULL")
	else:
		_show(IconKey.KeyState.READY, "SAVED_TEAM_SAVE", "SAVED_TEAM_SAVE_HELP")


## The key's state, for tests.
func get_key() -> IconKey:
	return _key


## Writes the left-out line for [param loaded] (nothing when nobody was left out).
func show_left_out(state: GameState, loaded: SavedTeamRules.Loaded) -> void:
	_line.text = left_out_text(state, loaded)


## The line now shown ("" for none).
func get_line() -> String:
	return _line.text


## "Left out: Lin (Team 2), Vasquez (injured)"; past [constant MAX_NAMES] names, "+N more".
func left_out_text(state: GameState, loaded: SavedTeamRules.Loaded) -> String:
	if loaded.left_out.is_empty():
		return ""
	var parts: PackedStringArray = []
	for person_id: StringName in loaded.left_out.slice(0, MAX_NAMES):
		var person: PersonState = state.staff.find_person(person_id)
		var reason: String = SavedTeamTabs.reason_text(state, person_id, loaded.reasons[person_id])
		parts.append("%s (%s)" % [SavedTeamTabs.surname(person), reason])
	var text: String = ", ".join(parts)
	if loaded.left_out.size() > MAX_NAMES:
		var more: String = tr(&"SAVED_TEAM_MORE").format(
			{"count": loaded.left_out.size() - MAX_NAMES}
		)
		text += ", " + more
	return tr(&"SAVED_TEAM_LEFT_OUT").format({"names": text})


func _show(key_state: IconKey.KeyState, label: String, help: String) -> void:
	_key.label = label
	_key.set_help(help)
	_key.set_state(key_state)
