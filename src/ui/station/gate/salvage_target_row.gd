class_name SalvageTargetRow
extends HBoxContainer
## The mission sheet's row of Salvage targets (M9-05): Search, then one crate key per recoverable
## target of the destination. Shown only while the leader sets a Salvage. Pressing a key asks for
## the target; the sheet puts it on the draft.
## Bible: docs/content/m9-expeditions-first.md sections 3 and 5

## A key was pressed: the target id (&"" to search).
signal target_chosen(target_id: StringName)


func _init() -> void:
	add_theme_constant_override(&"separation", 8)


## Fills the row for [param draft] in [param state].
func show_targets(state: GameState, draft: ExpeditionPlanDraft) -> void:
	clear()
	var search: IconKey = _key(&"eye", "STATION_MISSION_SEARCH")
	var searching: bool = draft.target_id.is_empty()
	search.set_state(IconKey.KeyState.ACTIVE if searching else IconKey.KeyState.READY)
	search.pressed.connect(target_chosen.emit.bind(&""))
	for target: WorldTarget in ExpeditionPlanDraft.targets(state, draft.world_id):
		var key: IconKey = _key(&"crate", String(target.name_key))
		var chosen: bool = target.id == draft.target_id
		key.set_state(IconKey.KeyState.ACTIVE if chosen else IconKey.KeyState.READY)
		key.pressed.connect(target_chosen.emit.bind(target.id))


## Empties the row.
func clear() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()


func _key(icon: StringName, help: String) -> IconKey:
	var key: IconKey = IconKey.new()
	key.icon_id = icon
	key.look = IconKey.Look.PAPER
	key.label_size = 16
	add_child(key)
	key.custom_minimum_size = Vector2(44, 44)
	key.set_help(help)
	return key
