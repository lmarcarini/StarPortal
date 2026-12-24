class_name FactionSystem
extends SimSystem
## Once a day: drops expired phone calls, rings the caller when due (CallerRules), then
## lets each met faction (in id order) with nothing pending and
## past its cooldown queue the best of its own contacts.
## Bible: docs/content/m4-core-systems.md section 2 (Faction-initiated contact)


## Returns &"factions".
func get_id() -> StringName:
	return &"factions"


## Every tick: rings the liaison's second call as soon as the opening checklist is complete
## ([method ring_excavation_call]) and the third as soon as the first team is home
## ([method ring_reports_call]), without waiting for the day round or its cooldown; ends Act 1 on
## first contact and rings the calls that follow a report on living people (Act1Rules)
## and on the dead city (KindredTrail).
func tick(state: GameState) -> void:
	ring_excavation_call(state)
	ring_reports_call(state)
	Act1Rules.end_act(state)
	if Act1Rules.call_due(state):
		_ring_committee(state, Act1Rules.CONVERSATION)
	if KindredTrail.call_due(state):
		_ring_committee(state, KindredTrail.CONVERSATION)


## The contact round. (Cultural exchange, S11, moves its faction one step through the
## project's own effect: alignment is static, with no daily favour; location-record.md
## section 7.)
func on_day(state: GameState) -> void:
	ContactRules.expire_calls(state)
	CallerRules.on_day(state)
	var ids: Array = state.faction_defs.keys()
	IdOrder.sort(ids)
	for id: StringName in ids:
		var faction: FactionDef = state.faction_defs[id]
		if not ContactRules.may_contact(state, faction):
			continue
		var conversation: StringName = ContactRules.pick_contact(state, faction)
		if not conversation.is_empty():
			ContactRules.queue(state, faction, conversation)


## Rings the liaison's first call (OpeningChecklist.BRIEFING) at once when it is what the
## Committee would pick now: GameSetup.build_new() calls it, so a new game starts with the
## call that sets the opening objectives instead of waiting for the first day round.
static func ring_first_call(state: GameState) -> void:
	var committee: FactionDef = state.faction_defs.get(FactionRules.COMMITTEE)
	if committee == null or not ContactRules.may_contact(state, committee):
		return
	if ContactRules.pick_contact(state, committee) == OpeningChecklist.BRIEFING:
		ContactRules.queue(state, committee, OpeningChecklist.BRIEFING)


## Rings the liaison's second call (OpeningChecklist.EXCAVATION, which hands over the photo of
## the first address) the moment the opening checklist is complete. The first call rang at
## tick 0 and the checklist takes hours, so the day round's faction_contact_days cooldown
## would hold it back for days (owner playtest 2026-12-10). Nothing happens while the
## Committee has a call pending or once the call was heard.
static func ring_excavation_call(state: GameState) -> void:
	if state.flags.get(OpeningChecklist.EXCAVATION_FLAG, false):
		return
	if OpeningChecklist.is_issued(state) and OpeningChecklist.is_complete(state):
		_ring_committee(state, OpeningChecklist.EXCAVATION)


## Rings the liaison's third call (ScriptedTrip.REPORTS, the congratulations that hand out the
## field training) the moment the scripted first trip is home, for the same reason (owner,
## 2026-12-21: story calls follow what the player does, never a wait). Nothing happens while the
## Committee has a call pending or once the call was heard.
static func ring_reports_call(state: GameState) -> void:
	if state.flags.get(ScriptedTrip.REPORTS_FLAG, false):
		return
	if state.flags.get(ScriptedTrip.DONE_FLAG, false):
		_ring_committee(state, ScriptedTrip.REPORTS)


## Queues [param conversation] now, whatever the Committee's cooldown, when it is what the
## Committee would pick and it has no call pending.
static func _ring_committee(state: GameState, conversation: StringName) -> void:
	if ContactRules.has_pending(state, FactionRules.COMMITTEE):
		return
	var committee: FactionDef = state.faction_defs.get(FactionRules.COMMITTEE)
	if committee == null or not state.factions.met.has(committee.id):
		return
	if ContactRules.pick_contact(state, committee) == conversation:
		ContactRules.queue(state, committee, conversation)
