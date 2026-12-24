class_name SalvageTargetRow
extends VBoxContainer
## The mission sheet's list of Salvage targets (M9-05): Search, then one line per recoverable
## target of the destination, each with its icon and its name (owner, 2026-12-24: a choice says
## what it is). Shown only while the leader sets a Salvage. Pressing a line asks for the target;
## the sheet puts it on the draft.
## Bible: docs/content/m9-expeditions-first.md sections 3 and 5

## A line was pressed: the target id (&"" to search).
signal target_chosen(target_id: StringName)


func _init() -> void:
	add_theme_constant_override(&"separation", 2)


## Fills the list for [param draft] in [param state].
func show_targets(state: GameState, draft: ExpeditionPlanDraft) -> void:
	clear()
	_add_line(&"STATION_MISSION_SEARCH", &"", draft.target_id)
	for target: WorldTarget in ExpeditionPlanDraft.targets(state, draft.world_id):
		_add_line(target.name_key, target.id, draft.target_id)


## Empties the list.
func clear() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()


## The lines shown, Search first.
func get_lines() -> Array[SalvageTargetLine]:
	var lines: Array[SalvageTargetLine] = []
	for child: Node in get_children():
		if child is SalvageTargetLine:
			lines.append(child as SalvageTargetLine)
	return lines


## The height of the lines shown, in pixels.
func lines_height() -> float:
	var count: int = get_child_count()
	return count * SalvageTargetLine.SIZE.y + maxi(0, count - 1) * 2.0


func _add_line(name_key: StringName, target_id: StringName, chosen: StringName) -> void:
	var line := SalvageTargetLine.new()
	line.is_search = target_id.is_empty()
	line.name_key = name_key
	line.is_chosen = target_id == chosen
	line.pressed.connect(target_chosen.emit.bind(target_id))
	add_child(line)
