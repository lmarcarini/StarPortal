class_name NameSlip
extends VBoxContainer
## Asks the player to name a location they have just seen for the first time (owner, 2027-01-01):
## a line that says so, the Name field and a SUGGEST key that fills it in (for a gamepad, or for
## a player with no idea). It shows only while the location has no name. The screen that holds it
## (DroneScreen, TeamReportScreen) keeps its way out shut until [method can_leave], and calls
## [method commit] on the way out.
## The clock is held while it asks.
## Bible: docs/content/location-record.md section 1 (the player names a location)

## The text changed: the way out is open when [param can_leave].
signal leave_changed(can_leave: bool)
## Enter was pressed on a good name, which is now saved.
signal named

## The SimClock hold reason while it asks.
const HOLD: StringName = &"naming"
const TITLE_SIZE: int = 20
const FIELD_SIZE: int = 22
const SUGGEST_SIZE: Vector2 = Vector2(130, 48)

var _simulation: Simulation = null
var _world_id: StringName = &""
var _presses: int = 0
var _holding_clock: bool = false
var _title := Label.new()
var _field := LineEdit.new()
var _suggest := Button.new()


func _init() -> void:
	name = &"NameSlip"
	visible = false
	add_theme_constant_override(&"separation", 6)
	_title.text = &"NAME_SLIP_TITLE"
	_title.add_theme_font_size_override(&"font_size", TITLE_SIZE)
	_title.add_theme_color_override(&"font_color", UiPalette.SELECT)
	add_child(_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	add_child(row)
	_field.name = "NameField"
	_field.max_length = WorldNames.MAX_LENGTH
	_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field.add_theme_font_size_override(&"font_size", FIELD_SIZE)
	_field.text_changed.connect(func(_text: String) -> void: leave_changed.emit(can_leave()))
	_field.text_submitted.connect(_on_submitted)
	row.add_child(_field)
	_suggest.name = "Suggest"
	_suggest.text = &"NAME_SLIP_SUGGEST"
	_suggest.custom_minimum_size = SUGGEST_SIZE
	_suggest.pressed.connect(_on_suggest)
	row.add_child(_suggest)


## Asks for the name of [param world_id], or hides when it needs none.
func ask(simulation: Simulation, world_id: StringName) -> void:
	_simulation = simulation
	_world_id = world_id
	_presses = 0
	_field.text = ""
	visible = simulation != null and WorldNames.needs_name(simulation.state, world_id)
	_hold_clock(visible)
	leave_changed.emit(can_leave())


## Asks for nothing.
func dismiss() -> void:
	visible = false
	_hold_clock(false)


## True while the slip waits for a name or shows the one just given.
func is_asking() -> bool:
	return visible


## True when nothing is asked or the field holds a name that can be saved.
func can_leave() -> bool:
	if not visible:
		return true
	return (
		not WorldNames.normalised(_field.text).is_empty()
		and WorldNames.name_errors(_field.text).is_empty()
	)


## Saves the name; false, with the field focused, when there is none to save yet.
func commit() -> bool:
	if not can_leave():
		_field.grab_focus()
		return false
	if not visible:
		return true
	var text: String = WorldNames.normalised(_field.text)
	if text != _simulation.state.worlds.name_of(_world_id):
		_simulation.submit(RenameWorldCommand.create(_world_id, text))
	return true


## Returns the Name field.
func get_field() -> LineEdit:
	return _field


## Returns the SUGGEST key.
func get_suggest_key() -> Button:
	return _suggest


func _on_submitted(_text: String) -> void:
	if commit():
		named.emit()


func _on_suggest() -> void:
	_field.text = NameIdeas.idea(_simulation.state, _world_id, _presses)
	_presses += 1
	_field.caret_column = _field.text.length()
	leave_changed.emit(can_leave())


func _hold_clock(on: bool) -> void:
	if on == _holding_clock:
		return
	_holding_clock = on
	if on:
		SimClock.hold(HOLD)
	else:
		SimClock.release(HOLD)


func _exit_tree() -> void:
	_hold_clock(false)
