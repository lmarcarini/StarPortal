class_name PlanTokenInput
extends RefCounted
## Mouse motion over the [BasePlan] while a staff token is held or hovered: moves the hover,
## starts the assign mode once a drag begins and reports the pointer to the level tabs.
## Bible: docs/content/interface-pass.md section 5


## Handles [param motion] for [param plan]; true while a token is being dragged.
static func motion(plan: BasePlan, motion_event: InputEventMouseMotion) -> bool:
	var layer: StaffLayer = plan.staff_layer
	var drag: TokenDrag = layer.drag
	layer.set_hovered(layer.token_at(motion_event.position))
	if drag.person_id == &"":
		return false
	if drag.move(motion_event.position):
		layer.assign.start(SimClock.simulation.state, drag.person_id)
	if drag.is_dragging():
		plan.drag_moved.emit(plan.get_global_transform() * motion_event.position)
		layer.queue_redraw()
	return drag.is_dragging()
