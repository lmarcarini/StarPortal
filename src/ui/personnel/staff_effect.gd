class_name StaffEffect
extends RefCounted
## What assigning a person changes, for the Assign… list of the Personnel tab
## (docs/content/m26-staff-and-money.md section 6): "research 60 to 90 pts/h" for a Research Lab,
## "building +22% to +27%" for a Workshop, "portal 20% to 40% steadier" for the Control Room, "" for
## any other room or a person already there. Read from ResearchRules, BuildSpeed and
## ControlRoomRules; pure, never changes the state.
## Bible: docs/content/m26-staff-and-money.md sections 3 and 6


## The effect line of assigning [param person] to [param room] in [param state], or "".
static func of_assign(state: GameState, room: RoomState, person: PersonState) -> String:
	if person.room_id == room.id:
		return ""
	var gain: int = LeanRules.room_skill(person)
	var leaving: RoomState = state.base.find_room(person.room_id)
	if leaving != null and leaving.def_id == room.def_id:
		gain = 0
	if room.def_id == ResearchRules.LAB_DEF:
		var skill: int = ResearchSpeed.skill(state, room)
		if leaving == room:
			return ""
		return _line(
			&"STAFF_EFFECT_SPEED",
			_points(state, skill),
			_points(state, skill + LeanRules.room_skill(person))
		)
	match room.def_id:
		BuildSpeed.WORKSHOP_DEF:
			var crew: int = _engineer_skill(state)
			return _line(&"STAFF_EFFECT_BUILD", _bonus(crew), _bonus(crew + gain))
		ControlRoomRules.DEF_ID:
			return ControlRoomText.gain(state, person)
	return ""


## Research points an hour of a Research Lab of [param state] with [param skill] in it.
static func _points(state: GameState, skill: int) -> int:
	return ResearchSpeed.points_at(ResearchSpeed.from_skill(state, skill))


static func _bonus(skill: int) -> int:
	var bonus: int = mini(
		BuildSpeed.MAX_BONUS, BuildSpeed.EMPTY_BONUS + BuildSpeed.BONUS_PER_SKILL * skill
	)
	return bonus * 100 / BuildSpeed.DENOMINATOR


static func _engineer_skill(state: GameState) -> int:
	var total: int = 0
	for room: RoomState in state.base.rooms:
		if room.def_id == BuildSpeed.WORKSHOP_DEF and PowerRules.is_standing(room):
			for person: PersonState in StaffRules.assigned(state, room):
				total += LeanRules.room_skill(person)
	return total


static func _line(key: StringName, before: int, after: int) -> String:
	return TranslationServer.translate(key).format({"before": before, "after": after})
