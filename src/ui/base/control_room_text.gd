class_name ControlRoomText
extends RefCounted
## What the Control Room's analysts give the portal, in words (owner, 2027-01-01): the lines
## under the staff row of its room card, each person's share ("+20%"), and what one more or one
## less changes. Pure.
## Bible: docs/content/m26-staff-and-money.md section 3


## The lines of the room card of [param room]; none for any other room.
static func lines(state: GameState, room: RoomState) -> Array[String]:
	var found: Array[String] = []
	if room.def_id != ControlRoomRules.DEF_ID or state.balance == null:
		return found
	var steady: int = ControlRoomRules.steadiness(state)
	if ControlRoomRules.can_dial(state):
		var minutes: int = GateQueries.open_ticks_at(state, steady)
		var base: int = GateQueries.open_ticks_at(state, 0)
		found.append(_tr(&"CONTROL_STEADY").format({"pct": steady}))
		found.append(_tr(&"CONTROL_OPEN").format({"minutes": minutes, "base": base}))
		var cut: int = ControlRoomRules.strain_cut(steady)
		found.append(_tr(&"CONTROL_STRAIN").format({"pct": cut}))
	else:
		found.append(_tr(&"CONTROL_NO_ANALYST"))
	var gate: GateState = state.gate
	var dialled: bool = gate.mode == GateState.RingMode.LOCKED and not gate.is_incoming_lock()
	if dialled and gate.steadiness != steady:
		found.append(_tr(&"CONTROL_NEXT_DIAL"))
	else:
		found.append(_tr(&"CONTROL_PER_SKILL").format({"pct": ControlRoomRules.STEADY_PER_SKILL}))
	return found


## "+20%": what [param person] gives in [param room], "+0%" while injured; "" in another room.
static func share(state: GameState, room: RoomState, person: PersonState) -> String:
	if room.def_id != ControlRoomRules.DEF_ID:
		return ""
	var given: int = 0
	if ControlRoomRules.is_fit(state, person):
		given = ControlRoomRules.share_of(person)
	return _tr(&"CONTROL_SHARE").format({"pct": given})


## What posting [param person] in the Control Room changes: "portal 20% to 40% steadier".
static func gain(state: GameState, person: PersonState) -> String:
	var people: Array[PersonState] = ControlRoomRules.crew(state)
	var key: StringName = &"STAFF_EFFECT_DIAL" if people.is_empty() else &"STAFF_EFFECT_PORTAL"
	var before: int = ControlRoomRules.steadiness_of(people)
	if ControlRoomRules.is_fit(state, person):
		people.append(person)
	elif people.is_empty():
		return ""
	var after: int = ControlRoomRules.steadiness_of(people)
	return _tr(key).format({"before": before, "after": after})


## What the portal loses while [param person], posted in the Control Room, is away.
static func loss(state: GameState, person: PersonState) -> String:
	var people: Array[PersonState] = ControlRoomRules.crew(state)
	var before: int = ControlRoomRules.steadiness_of(people)
	people.erase(person)
	if people.is_empty():
		return _tr(&"EXPEDITION_LOSS_DIAL")
	var after: int = ControlRoomRules.steadiness_of(people)
	return _tr(&"EXPEDITION_LOSS_PORTAL").format({"before": before, "after": after})


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
