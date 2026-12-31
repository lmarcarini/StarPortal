class_name TroubleRow
extends MarginContainer
## The check a team's leader calls about (owner, 2026-12-31), over the answers of the dialogue
## screen: the field day, the check and who rolls it, and the chance they had, drawn as on the team
## report (DebriefDayRow). Also the words of what each answer costs. Presentation only.
## Bible: docs/content/interface-rethink.md section 4 (A team in trouble calls)

## The outcome shown while the setback has not landed.
const PENDING: String = "pending"
## What each answer costs, by its text key.
const NOTES: Dictionary[StringName, StringName] = {
	&"CONV_TEAM_ORDER_WAIT_OUT": &"TROUBLE_COST_WAIT_OUT",
	&"CONV_TEAM_ORDER_LEAVE_IT": &"TROUBLE_COST_LEAVE_IT",
	&"CONV_TEAM_ORDER_COME_HOME": &"TROUBLE_COST_COME_HOME",
}


func _init() -> void:
	name = &"TroubleRow"
	visible = false


## Shows the check of the call open in [param state], or hides when it is about something else.
func show_call(state: GameState) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var plan: ExpeditionState = TeamContactRules.talk_target(state)
	visible = is_call(state) and plan != null and plan.trouble != null
	if not visible:
		return
	var row := DebriefDayRow.new()
	add_child(row)
	row.show_day(plan.day_results.size(), entry(state, plan.trouble))


## True while the conversation open in [param state] is a leader's call about trouble.
static func is_call(state: GameState) -> bool:
	var active: ActiveConversation = state.conversations.active
	return active != null and FieldTrouble.is_call(active.conversation)


## [param trouble] as a day of a trip's page (TripPage.days), its outcome PENDING.
static func entry(state: GameState, trouble: HeldTrouble) -> Dictionary:
	var roller: PersonState = state.staff.find_person(trouble.roller_id)
	var day: Dictionary = {
		"event_id": String(trouble.event_id),
		"roller": "" if roller == null else roller.name,
		"outcome": PENDING,
	}
	var def: FieldEventDef = FieldEvents.find(trouble.event_id)
	if roller != null and def != null and roller.role != def.role:
		day["untrained"] = true
	if trouble.chance >= 0:
		day["chance"] = trouble.chance
	return day


## What the answer [param text_key] costs in the call open in [param state]; "" when the call is
## about something else.
static func note(state: GameState, text_key: StringName) -> String:
	if not is_call(state) or not NOTES.has(text_key):
		return ""
	return String(TranslationServer.translate(NOTES[text_key]))
