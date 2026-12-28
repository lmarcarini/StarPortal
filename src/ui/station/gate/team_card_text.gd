class_name TeamCardText
extends RefCounted
## The team card's words (pure): "T-2 · Sill", its purpose, the time left "1 d 6 h" and the due
## date "Due 4 January", for one team (M10-04: several teams can be out, each with its number).
## Bible: docs/content/interface-reference.md section 5 (team_card); m10-many-teams.md section 3

## The call sign of a team with no number (saves and Log entries from before M10).
const CALL_SIGN: String = "T-1"


## "T-[param number]"; CALL_SIGN for no number (0).
static func call_sign(number: int) -> String:
	return CALL_SIGN if number <= 0 else "T-%d" % number


## "T-2 · Sill" for [param plan] in [param state].
static func title(state: GameState, plan: ExpeditionState) -> String:
	var world: String = AddressBookText.name_of_world(plan.world_id, state)
	return "%s · %s" % [call_sign(plan.number), world]


## What [param plan] is for: "Archaeological".
static func mission(plan: ExpeditionState) -> String:
	var key: String = "STATION_MISSION_KEY_" + PurposeRules.name_of(plan.purpose).to_upper()
	return _tr(key).capitalize()


## "1 d 6 h" left until [param plan] is due.
static func time_left(state: GameState, plan: ExpeditionState) -> String:
	return ProgressText.time_left(maxi(0, TeamContactRules.due_tick_of(plan) - state.clock.tick))


## "Health tracker: Dr Ana Reis has a light injury" for [param plan]; "" without the tracker (S24).
static func health(state: GameState, plan: ExpeditionState) -> String:
	if not TeamHealth.tracks(state) or not plan.is_out():
		return ""
	var parts: PackedStringArray = []
	if TeamHealth.in_trouble(state, plan):
		parts.append(_tr("STATION_TEAM_HEALTH_TROUBLE"))
	for person_id: StringName in TeamHealth.hurt(state, plan):
		var person: PersonState = state.staff.find_person(person_id)
		var key: String = (
			"STATION_TEAM_HEALTH_" + PersonState.INJURY_NAMES[person.injury].to_upper()
		)
		var left: String = ProgressText.time_left(person.recovery_left)
		parts.append(_tr(key).format({"name": person.name, "time": left}))
	if parts.is_empty():
		parts.append(_tr("STATION_TEAM_HEALTH_FINE"))
	return _tr("STATION_TEAM_HEALTH").format({"health": ", ".join(parts)})


## "Due 4 January" for [param plan].
static func due(plan: ExpeditionState) -> String:
	var tick: int = TeamContactRules.due_tick_of(plan)
	if tick < 0:
		return ""
	var date: Dictionary = TimeMath.date_of(tick)
	var month: String = _tr("COMMAND_MONTH_%d" % date["month"])
	return _tr(&"STATION_TEAM_DUE").format({"date": "%d %s" % [date["day"], month]})


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
