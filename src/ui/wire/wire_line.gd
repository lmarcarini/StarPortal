class_name WireLine
extends RefCounted
## The one short line under a wire card's title (interface-reference.md section 4: no
## sentences on the wire): "Research Lab · 2 scientists", "3 candidates available", the caller,
## the request. Empty when a kind has none. Pure.
## Bible: docs/content/interface-reference.md section 4 (the wire)


## The line of [param card] in [param state].
static func of(card: WireCardData, state: GameState) -> String:
	match card.kind:
		&"lab_idle":
			return _bench(card, state)
		&"team_returned":
			return card.place
		&"drone_lost":
			return _tr(&"WIRE_LINE_DRONE_LOST")
		&"research_done":
			return _tr(&"WIRE_LINE_LAB").format({"n": _count(state, &"role_scientist")})
		&"site_finished":
			return _site(card)
		&"staff_unassigned":
			return card.detail
		&"candidate_waiting":
			return _candidate(state)
		&"phone_call":
			return _caller(state)
		&"request_offered", &"new_research", &"alignment_changed", &"world_reported", &"new_papers":
			return card.detail
		&"opening_checklist":
			return _tr(&"WIRE_LINE_CHECKLIST").format(
				{"n": OpeningChecklist.done_count(state), "total": OpeningChecklist.LINES.size()}
			)
		&"incoming_call":
			return _tr(&"WIRE_LINE_INCOMING")
		&"blackout":
			return _tr(&"WIRE_LINE_BLACKOUT")
	return ""


## The words of [param card] on the news line: its sentence, or its title and line for the
## kinds whose detail is no sentence ("REPORT PAID · SILL · $340k").
static func news(card: WireCardData) -> String:
	if card.kind == &"world_reported" or card.kind == &"new_research":
		return "%s · %s" % [_tr(card.title_key), card.detail]
	return card.detail


## The finished room's name, or how many rooms wait when the card stands for several.
static func _site(card: WireCardData) -> String:
	if not card.group.is_empty():
		return _tr(&"WIRE_LINE_SITES").format({"n": card.group.size()})
	return "" if card.entry == null else str(card.entry.args.get("name", ""))


## The idle bench: its room's name and how many work there.
static func _bench(card: WireCardData, state: GameState) -> String:
	var id: StringName = &""
	if card.entry != null:
		id = StringName(str(card.entry.args.get("room", "")))
	var room: RoomState = state.base.find_room(id)
	var def: RoomDef = null if room == null else state.room_defs.get(room.def_id)
	if def == null:
		return ""
	var staff: int = (
		state.staff.people.filter(func(p: PersonState) -> bool: return p.room_id == id).size()
	)
	return _tr(&"WIRE_LINE_BENCH").format({"room": _tr(def.name_key), "n": staff})


static func _count(state: GameState, role: StringName) -> int:
	return state.staff.people.filter(func(p: PersonState) -> bool: return p.role == role).size()


static func _candidate(state: GameState) -> String:
	var count: int = state.recruitment.candidates.size()
	if count == 0:
		return ""
	return _tr(&"WIRE_LINE_CANDIDATES").format({"n": count})


static func _caller(state: GameState) -> String:
	var index: int = ContactRules.next_pending(state, &"phone")
	if index < 0:
		return ""
	var faction_id: StringName = state.factions.pending[index].faction
	var faction: FactionDef = state.faction_defs.get(faction_id)
	if faction == null and not CallerRules.name_of(faction_id).is_empty():
		return CallerRules.name_of(faction_id)
	return String(faction_id) if faction == null else _tr(faction.name_key)


static func _tr(key: StringName) -> String:
	return TranslationServer.translate(key)
