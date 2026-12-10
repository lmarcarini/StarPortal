class_name RoomDoorList
extends VBoxContainer
## The DOORS section of the room panel (M16-03): one row per door of the selected room (its
## side and state) with UPGRADE for a plain door, SEAL or OPEN for a built blast door, and plating
## for a built blast door that has none, each an icon key. UPGRADE and plating stay hidden until
## their research is done (owner playtest 2026-12-10). A room with no door says NO WAY IN. Submits
## UpgradeRoomDoorCommand, SetRoomDoorCommand and InstallCommand, also while paused.
## Bible: docs/content/base-3d.md section 5

## The icon drawn over each door key's label.
const ICONS: Dictionary[StringName, StringName] = {
	&"ROOM_DOOR_UPGRADE_KEY": &"blast_door",
	&"ROOM_DOOR_SEAL_KEY": &"lock",
	&"ROOM_DOOR_OPEN_KEY": &"unlock",
	&"ROOM_DOOR_PLATING_KEY": &"plating",
}

var _room_id: StringName = &""
var _title := Label.new()
# The key row of the door being added (_add_row), else null.
var _keys: HBoxContainer = null


func _init() -> void:
	name = &"RoomDoorList"
	visible = false
	_title.text = &"ROOM_DOORS_TITLE"
	_title.add_theme_font_size_override(&"font_size", 16)
	_title.add_theme_color_override(&"font_color", RefPaint.DIM)
	add_child(_title)


func _enter_tree() -> void:
	EventBus.room_doors_changed.connect(_on_changed)
	EventBus.installation_changed.connect(_on_changed)
	EventBus.day_started.connect(_on_changed)


func _exit_tree() -> void:
	EventBus.room_doors_changed.disconnect(_on_changed)
	EventBus.installation_changed.disconnect(_on_changed)
	EventBus.day_started.disconnect(_on_changed)


func _on_changed(_value: Variant = null) -> void:
	if visible:
		refresh()


## Shows the doors of [param room] (null hides the section; halls have none).
func show_room(room: RoomState) -> void:
	_room_id = room.id if room != null and not RoomDoors.is_hall(room.def_id) else &""
	refresh()


## Rereads the room from the running simulation.
func refresh() -> void:
	for child: Node in get_children():
		if child != _title:
			remove_child(child)
			child.queue_free()
	var simulation: Simulation = SimClock.simulation
	var room: RoomState = null
	if simulation != null and not _room_id.is_empty():
		room = simulation.state.base.find_room(_room_id)
	visible = room != null and room.is_built()
	if not visible:
		return
	if room.doors.is_empty():
		_add_note(tr(&"ROOM_DOORS_NONE"))
	for index: int in room.doors.size():
		_add_row(simulation.state, room, room.doors[index], index + 1)


## The row text of [param door], number [param number]: its side and state.
static func row_text(door: RoomDoorState, number: int, build_ticks: int) -> String:
	var state_key: StringName = &"ROOM_DOOR_STATE_PLAIN"
	var percent: int = 0
	if door.kind == RoomDoorState.Kind.BLAST:
		state_key = (
			&"ROOM_DOOR_STATE_BLAST_SEALED" if door.blocks() else &"ROOM_DOOR_STATE_BLAST_OPEN"
		)
		if door.build_ticks_left > 0:
			state_key = &"ROOM_DOOR_STATE_BUILDING"
			percent = 100 - door.build_ticks_left * 100 / maxi(1, build_ticks)
	var state_text: String = TranslationServer.translate(state_key).format({"percent": percent})
	if RoomBlast.plated(door):
		state_text += TranslationServer.translate(&"ROOM_DOOR_PLATED")
	return (
		TranslationServer
		. translate(&"ROOM_DOOR_ROW")
		. format(
			{
				"n": number,
				"side": TranslationServer.translate(StringName("ROOM_DOOR_SIDE_%d" % door.side)),
				"state": state_text,
			}
		)
	)


func _add_note(text: String) -> void:
	var note := Label.new()
	note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override(&"font_color", RefPaint.RED)
	note.text = text
	add_child(note)


func _add_row(state: GameState, room: RoomState, door: RoomDoorState, number: int) -> void:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = row_text(door, number, state.balance.door_build_ticks)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(40, 0)
	add_child(label)
	_keys = HBoxContainer.new()
	_keys.add_theme_constant_override(&"separation", 8)
	if door.kind == RoomDoorState.Kind.PLAIN:
		_add_upgrade(state, room, door)
	elif door.build_ticks_left == 0:
		_add_toggle(room, door)
		_add_plating(state, room, door)
	if _keys.get_child_count() > 0:
		add_child(_keys)
	else:
		_keys.free()
	_keys = null


func _add_upgrade(state: GameState, room: RoomState, door: RoomDoorState) -> void:
	if room.def_id == StartingBase.GATE_ROOM_DEF:
		return
	var text: String = (
		tr(&"ROOM_DOOR_UPGRADE")
		. format(
			{
				"cost": MoneyLabel.format_k(state.balance.door_cost_k),
				"time": BuildText.duration(state.balance.door_build_ticks),
			}
		)
	)
	var command: Command = UpgradeRoomDoorCommand.create(room.id, door.cell, door.side)
	var check: CommandResult = command.validate(state)
	if check.error_code == &"needs_research":
		return
	var reason: String = (
		"" if check.is_ok else BuildText.reason(check, state, state.balance.door_cost_k)
	)
	_add_key(&"ROOM_DOOR_UPGRADE_KEY", text, reason, command)


func _add_toggle(room: RoomState, door: RoomDoorState) -> void:
	var sealed: bool = door.mode == RoomDoorState.Mode.SEALED
	var to_mode: RoomDoorState.Mode = (
		RoomDoorState.Mode.OPEN if sealed else RoomDoorState.Mode.SEALED
	)
	var command: Command = SetRoomDoorCommand.create(room.id, door.cell, door.side, to_mode)
	var key: StringName = &"ROOM_DOOR_OPEN_KEY" if sealed else &"ROOM_DOOR_SEAL_KEY"
	_add_key(key, tr(key), "", command)


func _add_plating(state: GameState, room: RoomState, door: RoomDoorState) -> void:
	var def: InstallationDef = state.installation_defs.get(SentryRules.PLATING)
	if def == null or RoomBlast.plated(door) or not door.installations.is_empty():
		return
	if not InstallList.is_researched(state, def):
		return
	var command: Command = InstallCommand.create_room_door(
		room.id, door.cell, door.side, SentryRules.PLATING
	)
	var text: String = tr(&"ROOM_DOOR_PLATING").format(
		{"cost": MoneyLabel.format_k(def.cost_k), "time": BuildText.duration(def.build_ticks)}
	)
	var check: CommandResult = command.validate(state)
	var reason: String = "" if check.is_ok else BuildText.reason(check, state, def.cost_k)
	_add_key(&"ROOM_DOOR_PLATING_KEY", text, reason, command)


func _add_key(label: StringName, text: String, reason: String, command: Command) -> void:
	var button := RefKey.new()
	button.label = label
	button.icon_id = ICONS.get(label, &"")
	button.label_size = 16
	button.custom_minimum_size = Vector2(120, 72)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.text = text
	button.disabled = not reason.is_empty()
	button.set_help(text if reason.is_empty() else "%s\n%s" % [text, reason])
	button.pressed.connect(_submit.bind(command))
	_keys.add_child(button)


func _submit(command: Command) -> void:
	var simulation: Simulation = SimClock.simulation
	if simulation != null:
		simulation.submit(command)
	refresh()
