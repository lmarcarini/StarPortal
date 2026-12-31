class_name OpeningChecklist
extends RefCounted
## The opening checklist the liaison's first call leaves on the wire (M14-02): switch the
## Power Plant on, build a Capacitor Bank, staff the Control Room. Every line is derived from
## the state (nothing is saved), so each ticks as soon as it holds; the checklist is complete
## when all three hold at once. From then on it is finished for good, whatever the base does
## later: its request stays fulfilled. M14-03 starts the second call from [method is_finished].
## Bible: docs/content/location-record.md section 1

## Line ids, in the order they are listed.
const PLANT: StringName = &"plant"
const BANK: StringName = &"bank"
const STAFF: StringName = &"staff"
const LINES: Array[StringName] = [PLANT, BANK, STAFF]
## The conversation whose end hands the checklist over.
const BRIEFING: StringName = &"conv_committee_briefing"
## The request the briefing issues; fulfilled, it keeps the checklist finished.
const REQUEST: StringName = &"request_opening"
## The liaison's second call, rung once the checklist is complete, and the flag it sets.
const EXCAVATION: StringName = &"conv_committee_excavation"
const EXCAVATION_FLAG: StringName = &"excavation_call_made"
## The Control Room's def id.
const CONTROL_DEF: StringName = &"room_control"


## True once the liaison's first call has ended: from then on the checklist is on the wire.
static func is_issued(state: GameState) -> bool:
	return state.factions.used.has(BRIEFING)


## True when line [param line] holds in [param state].
static func is_done(state: GameState, line: StringName) -> bool:
	match line:
		PLANT:
			return _plant_on(state)
		BANK:
			return _bank_built(state)
		STAFF:
			return _control_staffed(state)
	return false


## How many of the lines hold.
static func done_count(state: GameState) -> int:
	var count: int = 0
	for line: StringName in LINES:
		if is_done(state, line):
			count += 1
	return count


## True when every line holds now.
static func is_complete(state: GameState) -> bool:
	return done_count(state) == LINES.size()


## True once the issued checklist has been completed (the signal M14-03 waits for): it holds
## now, its request was fulfilled, or the second call was already heard. Taking the analyst out
## of the Control Room afterwards does not reopen it.
static func is_finished(state: GameState) -> bool:
	if not is_issued(state):
		return false
	if state.flags.get(EXCAVATION_FLAG, false) == true or is_complete(state):
		return true
	return state.requests.items.any(
		func(record: RequestRecord) -> bool:
			return (
				record.request == REQUEST and record.state == RequestRecord.RequestState.FULFILLED
			)
	)


## True while the checklist is on the wire: issued and not yet finished.
static func is_open(state: GameState) -> bool:
	return is_issued(state) and not is_finished(state)


## The lines as text, one per row, "[x] Switch the Power Plant on" or "[ ] ...".
static func text(state: GameState) -> String:
	var rows: PackedStringArray = []
	for line: StringName in LINES:
		var mark: String = "[x]" if is_done(state, line) else "[ ]"
		var label: String = TranslationServer.translate("CHECKLIST_" + String(line).to_upper())
		rows.append("%s %s" % [mark, label])
	return "\n".join(rows)


static func _plant_on(state: GameState) -> bool:
	for room: RoomState in state.base.rooms:
		if room.def_id != StartingBase.PLANT_DEF:
			continue
		var def: RoomDef = state.room_defs.get(room.def_id)
		if PowerRules.is_running(room, def):
			return true
	return false


static func _bank_built(state: GameState) -> bool:
	for room: RoomState in state.base.rooms:
		var def: RoomDef = state.room_defs.get(room.def_id)
		if PowerRules.is_bank(def) and PowerRules.is_standing(room):
			return true
	return false


static func _control_staffed(state: GameState) -> bool:
	for room: RoomState in state.base.rooms:
		if room.def_id == CONTROL_DEF and PowerRules.is_standing(room):
			return not StaffRules.assigned(state, room).is_empty()
	return false
