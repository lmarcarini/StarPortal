class_name InstallList
extends VBoxContainer
## The INSTALLATIONS section of the room panel (M4c-19): the room's addon slots as tiles
## (AddonSlots: filled ones show their icon), then each installation on the room (built,
## or its progress while it is a site) with its icon, Remove and the refund (none on one
## that came with its research); then, under
## AVAILABLE, one row per researched installation that fits this room: its icon key, name,
## price and time, greyed with the reason when not affordable. Installations whose research is
## not done are hidden (owner playtest 2026-12-10). Submits InstallCommand /
## RemoveInstallationCommand.
## Bible: docs/content/m4c-incursions.md section 6

## Icon drawn for an installation def that names none.
const DEFAULT_ICON: StringName = &"plus"

var _room_id: StringName = &""
var _title := Label.new()
var _available := Label.new()


func _init() -> void:
	name = &"InstallList"
	visible = false
	_title.text = &"INSTALL_TITLE"
	_title.add_theme_font_size_override(&"font_size", 16)
	_title.add_theme_color_override(&"font_color", RefPaint.DIM)
	_title.add_theme_font_override(
		&"font", RefText.make(RefText.LABEL_MEDIUM, 0, RefPaint.DIM, 2.0).get_font()
	)
	add_child(_title)
	_available.text = &"INSTALL_AVAILABLE"
	_available.add_theme_font_size_override(&"font_size", 16)
	_available.add_theme_color_override(&"font_color", RefPaint.DIM)
	add_child(_available)


func _enter_tree() -> void:
	EventBus.installation_changed.connect(_on_changed)
	EventBus.day_started.connect(_on_changed)


func _exit_tree() -> void:
	EventBus.installation_changed.disconnect(_on_changed)
	EventBus.day_started.disconnect(_on_changed)


func _on_changed(_value: Variant = null) -> void:
	if visible:
		refresh()


## Shows the installations of [param room] (null hides the section).
func show_room(room: RoomState) -> void:
	_room_id = room.id if room != null else &""
	refresh()


## Rereads the room from the running simulation.
func refresh() -> void:
	for child: Node in get_children():
		if child != _title and child != _available:
			remove_child(child)
			child.queue_free()
	var simulation: Simulation = SimClock.simulation
	var room: RoomState = null
	if simulation != null and not _room_id.is_empty():
		room = simulation.state.base.find_room(_room_id)
	var offers: Array[InstallationDef] = []
	if room != null:
		offers = fitting(simulation.state, room)
	visible = room != null and (not room.installations.is_empty() or not offers.is_empty())
	if not visible:
		return
	_add_slots(simulation.state, room)
	_title.visible = not room.installations.is_empty()
	move_child(_title, get_child_count() - 1)
	for item: InstallationState in room.installations:
		_add_installed(simulation.state, item)
	_available.visible = not offers.is_empty()
	move_child(_available, get_child_count() - 1)
	for def: InstallationDef in offers:
		_add_offer(simulation.state, room, def)


## The installation defs of [param state] that fit [param room], are researched and it has
## room for, by id.
static func fitting(state: GameState, room: RoomState) -> Array[InstallationDef]:
	var found: Array[InstallationDef] = []
	var ids: Array = state.installation_defs.keys()
	IdOrder.sort(ids)
	for id: StringName in ids:
		var def: InstallationDef = state.installation_defs[id]
		if not def.fits_room(room.def_id) or not is_researched(state, def):
			continue
		if InstallationRules.count(room.installations, id) < def.max_per_host:
			found.append(def)
	return found


## True when [param def] needs no research or its research is done.
static func is_researched(state: GameState, def: InstallationDef) -> bool:
	return def.requires_research.is_empty() or state.research.done.has(def.requires_research)


## The icon id of [param def] (DEFAULT_ICON when it names none).
static func icon_of(def: InstallationDef) -> StringName:
	return def.icon if def != null and not def.icon.is_empty() else DEFAULT_ICON


## The button text and refusal for installing [param def] on [param room].
static func offer_text(state: GameState, room: RoomState, def: InstallationDef) -> Array[String]:
	var text: String = (
		TranslationServer
		. translate(&"INSTALL_OFFER")
		. format(
			{
				"name": TranslationServer.translate(def.name_key),
				"cost": MoneyLabel.format_k(def.cost_k),
				"time": BuildText.duration(def.build_ticks),
			}
		)
	)
	var check: CommandResult = InstallationRules.can_install(state, def.id, room)
	var reason: String = ""
	if check.error_code == &"not_researched":
		var project: ResearchDef = state.research_defs.get(def.requires_research)
		var project_name: String = (
			TranslationServer.translate(project.name_key)
			if project != null
			else String(def.requires_research)
		)
		reason = TranslationServer.translate(&"INSTALL_LOCKED").format({"name": project_name})
	elif not check.is_ok:
		reason = BuildText.reason(check, state, def.cost_k)
	return [text, reason]


## The "ADDON SLOTS 1/2" text for [param room] of [param state].
static func slots_text(state: GameState, room: RoomState) -> String:
	return (
		TranslationServer
		. translate(&"INSTALL_SLOTS")
		. format(
			{
				"used": AddonSlots.used(state, room).size(),
				"total": AddonSlots.count_of(state, room),
			}
		)
	)


func _add_slots(state: GameState, room: RoomState) -> void:
	var total: int = AddonSlots.count_of(state, room)
	if total == 0:
		return
	var row := HBoxContainer.new()
	row.name = &"Slots"
	row.add_theme_constant_override(&"separation", 6)
	var label: Label = _line(slots_text(state, room), 16, RefPaint.DIM)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(label)
	var used: Array[InstallationState] = AddonSlots.used(state, room)
	for index: int in maxi(total, used.size()):
		var tile: RefKey = _icon_key(&"", Vector2(40, 40))
		tile.focus_mode = Control.FOCUS_NONE
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.style = RefPaint.KeyStyle.OFF
		if index < used.size():
			var def: InstallationDef = state.installation_defs.get(used[index].def)
			tile.icon_id = icon_of(def)
			tile.style = (
				RefPaint.KeyStyle.LIT if used[index].is_built() else RefPaint.KeyStyle.STEEL
			)
		row.add_child(tile)
	add_child(row)


func _add_installed(state: GameState, item: InstallationState) -> void:
	var def: InstallationDef = state.installation_defs.get(item.def)
	var row := HBoxContainer.new()
	row.name = &"Installed"
	row.add_theme_constant_override(&"separation", 10)
	var name_text: String = tr(def.name_key) if def != null else String(item.def)
	var plate: RefKey = _icon_key(icon_of(def), Vector2(48, 48))
	plate.focus_mode = Control.FOCUS_NONE
	plate.style = RefPaint.KeyStyle.LIT if item.is_built() else RefPaint.KeyStyle.STEEL
	plate.set_help(_help(name_text, def, ""))
	row.add_child(plate)
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if not item.is_built() and def != null:
		var done: int = 100 - item.build_ticks_left * 100 / maxi(1, def.build_ticks)
		name_text = tr(&"INSTALL_BUILDING").format({"name": name_text, "percent": done})
	label.text = name_text
	# Wraps in whatever the button leaves, so a long name never pushes Remove off the panel.
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(40, 0)
	row.add_child(label)
	add_child(row)
	if InstallationRules.is_fixed(state, item.def):
		return
	var remove := RefKey.new()
	remove.label = &"INSTALL_REMOVE_KEY"
	remove.label_size = 16
	remove.custom_minimum_size = Vector2(110, 40)
	remove.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	remove.text = tr(&"INSTALL_REMOVE").format(
		{"refund": MoneyLabel.format_k(InstallationRules.refund_k(item))}
	)
	remove.set_help(remove.text)
	remove.pressed.connect(_submit.bind(RemoveInstallationCommand.create(_room_id, item.def)))
	row.add_child(remove)


func _add_offer(state: GameState, room: RoomState, def: InstallationDef) -> void:
	var texts: Array[String] = offer_text(state, room, def)
	var row := HBoxContainer.new()
	row.name = &"Offer"
	row.add_theme_constant_override(&"separation", 10)
	var button: RefKey = _icon_key(icon_of(def), Vector2(64, 64))
	button.style = RefPaint.KeyStyle.AMBER
	button.text = texts[0]
	button.disabled = not texts[1].is_empty()
	button.set_help(_help(texts[0], def, texts[1]))
	button.pressed.connect(_submit.bind(InstallCommand.create(_room_id, def.id)))
	row.add_child(button)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override(&"separation", 0)
	lines.add_child(_line(tr(def.name_key), 16, RefPaint.TEXT))
	var meta: String = (
		"%s · %s" % [MoneyLabel.format_k(def.cost_k), BuildText.duration(def.build_ticks)]
	)
	lines.add_child(_line(meta, 14, RefPaint.DIM))
	if not texts[1].is_empty():
		lines.add_child(_line(texts[1], 14, RefPaint.RED))
	row.add_child(lines)
	add_child(row)


static func _icon_key(icon: StringName, side: Vector2) -> RefKey:
	var key := RefKey.new()
	key.icon_id = icon
	key.clip_text = true
	key.custom_minimum_size = side
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return key


static func _line(text: String, font_size: int, ink: Color) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(40, 0)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", ink)
	return label


# The hover card: [param heading], what [param def] does, and [param reason] when refused.
static func _help(heading: String, def: InstallationDef, reason: String) -> String:
	var parts: Array[String] = [heading]
	if def != null and not def.effect_key.is_empty():
		parts.append(TranslationServer.translate(def.effect_key))
	if not reason.is_empty():
		parts.append(reason)
	return "\n".join(parts)


func _submit(command: Command) -> void:
	var simulation: Simulation = SimClock.simulation
	if simulation != null:
		simulation.submit(command)
	refresh()
