class_name SecurityLayer
extends Control
## What the security picture remembers (M4c-11): where each intruder group was last seen
## (a hollow diamond fading over SightRules.FADE_TICKS), the rooms a seen group is heading
## for, and the squad whose path is previewed. PlanTags draws the marks over the 3D view
## (M16-19). Reads the state only.
## Bible: docs/content/m4c-incursions.md section 7

## Last sighting of each group index: [cell, tick].
var last_seen: Dictionary[int, Array] = {}
## Rooms marked as the objective.
var targets: Array[StringName] = []
## The squad whose path to the plan's cursor is previewed (M4c-12), or &"".
var preview_squad: StringName = &""


func _init() -> void:
	name = &"SecurityLayer"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _process(_delta: float) -> void:
	var simulation: Simulation = SimClock.simulation
	if simulation == null:
		return
	var state: GameState = simulation.state
	if state.incursion.is_active() or not state.security.squads.is_empty():
		update_from(state)
	elif not last_seen.is_empty():
		last_seen.clear()
		targets.clear()


## Records sightings and objective marks from [param state].
func update_from(state: GameState) -> void:
	for index: int in state.incursion.groups.size():
		var group: IntruderGroup = state.incursion.groups[index]
		if group.standing().is_empty() or not SightRules.visible(state, group):
			continue
		last_seen[index] = [group.pos(), state.clock.tick]
		if not group.target_room.is_empty() and not targets.has(group.target_room):
			targets.append(group.target_room)
