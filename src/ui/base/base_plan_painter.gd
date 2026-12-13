class_name BasePlanPainter
extends RefCounted
## The plan's measures and room states (docs/content/interface-pass.md section 5). The 2D
## painting that lived here went with the switch to the 3D view (M16-19): the plan is now the
## input layer under the 3D picture, and these are the units it still works in.
## Bible: docs/content/interface-pass.md section 5, docs/content/m2-base.md section 6

## Plan pixels per cell at 1x zoom.
const CELL: float = 24.0

const ON: StringName = &"on"
const OFF: StringName = &"off"
const SITE: StringName = &"site"
const COMING_DOWN: StringName = &"coming_down"


## The plan state of [param room] of [param def]: site, coming down, on or off. A bank shows on
## when it stands (its charging is shown by the POWER tray).
static func state_of(room: RoomState, def: RoomDef) -> StringName:
	if not room.is_built():
		return SITE
	if room.is_demolishing():
		return COMING_DOWN
	if def == null or PowerRules.is_running(room, def) or not PowerRules.has_switch(def):
		return ON
	return OFF
