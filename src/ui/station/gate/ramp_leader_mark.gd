class_name RampLeaderMark
extends RefCounted
## Who wears the leader's mark in the Gate hall (M9-07, docs/content/m9-expeditions-first.md
## section 5): the first person on the ramp while the mission sheet is open, in the sheet's
## purpose colour; else the leader of the team walking through (sent or coming home), in its
## purpose colour. Exactly one sprite shows the mark (StaffSprite3D.set_leader_mark).
## Bible: docs/content/m9-expeditions-first.md section 5

## Who wears the mark now, or &"".
var marked: StringName = &""
var _leader: StringName = &""
var _ink: Color = Color.WHITE


## Remembers the first of [param ids] as the walking team's leader, of [param purpose].
func lead(ids: Array[StringName], purpose: int) -> void:
	_leader = ids[0] if not ids.is_empty() else &""
	_ink = ink_of(purpose)


## The mark's colour for [param purpose]: the purpose colour, lightened to read in the dark.
static func ink_of(purpose: int) -> Color:
	return PurposeLook.colour(purpose).lightened(0.1)


## Moves the mark: [param ramp] (ids, first leads) while the [param sheet] (a MissionSheet,
## untyped) is open, else the leader while among [param walking]; on [param sprites].
func update(
	sprites: Dictionary[StringName, StaffSprite3D],
	ramp: Array[StringName],
	walking: Array,
	sheet: Object
) -> void:
	var wanted: StringName = &""
	var ink: Color = _ink
	if not ramp.is_empty():
		wanted = ramp[0]
		var purpose: Variant = sheet.call(&"get_purpose") if sheet != null else 0
		var purpose_id: int = type_convert(purpose, TYPE_INT)
		ink = ink_of(purpose_id)
	elif _leader in walking:
		wanted = _leader
	if marked != wanted and sprites.has(marked):
		sprites[marked].set_leader_mark(false)
	marked = wanted
	if sprites.has(wanted):
		sprites[wanted].set_leader_mark(true, ink)
