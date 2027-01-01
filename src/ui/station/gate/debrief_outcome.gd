class_name DebriefOutcome
extends RefCounted
## The top of the team report (owner, 2026-12-31): one line that always says both how the job went
## and how the team is ("Job done, 2 hurt"), why a job was not done and what it takes to go back,
## and a sentence or two from the leader. Reads the debrief, its trip page and the state; pure,
## translated with the TranslationServer so it stays static.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)

## The text key part of each outcome (DebriefRules.Outcome order).
const NAMES: Array[String] = ["SUCCESS", "FAILED", "EARLY", "RESCUED", "LOST"]


## "Job done, 2 hurt": the job, then the team.
static func headline(debrief: DebriefRules.Debrief) -> String:
	var job: String = "TURNED_BACK" if is_turned_back(debrief) else NAMES[debrief.outcome]
	var parts: PackedStringArray = [_tr(StringName("DEBRIEF_JOB_" + job))]
	if debrief.outcome == DebriefRules.Outcome.LOST:
		return parts[0]
	var dead: int = count_dead(debrief)
	var hurt: int = count_hurt(debrief)
	if dead > 0:
		parts.append(_count(&"DEBRIEF_TEAM_DEAD", dead))
	if hurt > 0:
		parts.append(_count(&"DEBRIEF_TEAM_HURT", hurt))
	if dead + hurt == 0:
		parts.append(_tr(&"DEBRIEF_TEAM_WELL"))
	return ", ".join(parts)


## The headline's colour: green only when the job was done and nobody was hurt; red when it failed
## or somebody died.
static func colour(debrief: DebriefRules.Debrief) -> Color:
	var bad: Array[DebriefRules.Outcome] = [DebriefRules.Outcome.FAILED, DebriefRules.Outcome.LOST]
	if debrief.outcome in bad or count_dead(debrief) > 0:
		return UiPalette.ALARM
	var good: bool = debrief.outcome == DebriefRules.Outcome.SUCCESS and count_hurt(debrief) == 0
	return UiPalette.GOOD if good else UiPalette.WARN


## How the leader looks (ConversationNodeDef.MOODS): grief for the dead first, then their own wound,
## then the others', and then how the job went.
static func mood(debrief: DebriefRules.Debrief) -> StringName:
	if debrief.outcome == DebriefRules.Outcome.LOST or count_dead(debrief) > 0:
		return &"sad"
	if is_leader_hurt(debrief):
		return &"pained"
	if count_hurt(debrief) > 0 or debrief.outcome == DebriefRules.Outcome.FAILED:
		return &"worried"
	return &"pleased" if debrief.outcome == DebriefRules.Outcome.SUCCESS else &"wary"


## True when the team's leader came home hurt.
static func is_leader_hurt(debrief: DebriefRules.Debrief) -> bool:
	if debrief.page != null:
		return debrief.page.injuries.has(debrief.leader_id)
	return debrief.people.any(
		func(p: PersonState) -> bool: return p.id == debrief.leader_id and p.is_injured()
	)


## Members who did not survive.
static func count_dead(debrief: DebriefRules.Debrief) -> int:
	return 0 if debrief.page == null else debrief.page.injuries.values().count("deceased")


## Living members who came home hurt.
static func count_hurt(debrief: DebriefRules.Debrief) -> int:
	if debrief.page != null:
		return debrief.page.injuries.size() - count_dead(debrief)
	return debrief.people.filter(func(p: PersonState) -> bool: return p.is_injured()).size()


## True when the team found a condition nobody could work in and came straight home.
static func is_turned_back(debrief: DebriefRules.Debrief) -> bool:
	return _days(debrief).any(
		func(day: Dictionary) -> bool: return day.get("outcome") == TripPages.TURNED_BACK
	)


## Why the job was not done, in a sentence; "" when it was. Says too how long a closed Shutter kept
## the team out.
static func why(debrief: DebriefRules.Debrief) -> String:
	var parts: PackedStringArray = []
	if is_turned_back(debrief):
		parts.append(_why_turned_back(debrief))
	elif debrief.outcome == DebriefRules.Outcome.FAILED:
		parts.append(_why_failed(debrief))
	elif debrief.outcome != DebriefRules.Outcome.SUCCESS:
		parts.append(_tr(StringName("DEBRIEF_VERDICT_" + NAMES[debrief.outcome])))
	if debrief.shut_out > 0:
		var hours: int = debrief.shut_out * TeamReturn.RETRY_TICKS / 60
		parts.append(_tr(&"DEBRIEF_SHUT_OUT").format({"hours": hours}))
	return " ".join(parts)


## What a team needs to go back where this one was turned back: the kits to pack, or to develop
## first; "" for any other trip.
static func needs(debrief: DebriefRules.Debrief, state: GameState) -> String:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, debrief.world_id)
	var lines: PackedStringArray = []
	if facts == null:
		return ""
	for condition: KitDef.Condition in _conditions(debrief):
		var kit: StringName = ConditionRules.kit_for(
			condition, ConditionRules.band(facts, condition)
		)
		if kit.is_empty():
			continue
		var ready: bool = kit in state.research.kits
		var key: StringName = &"DEBRIEF_NEEDS_PACK" if ready else &"DEBRIEF_NEEDS_DEVELOP"
		lines.append(_tr(key).format({"kit": _tr(LoadoutRules.name_key(kit))}))
	return " ".join(lines)


## What the leader says about the trip; "" when nobody is there to say it.
static func words(debrief: DebriefRules.Debrief) -> String:
	if debrief.outcome == DebriefRules.Outcome.LOST or debrief.leader.is_empty():
		return ""
	if debrief.page != null:
		if debrief.page.injuries.get(String(debrief.leader_id), "") == "deceased":
			return ""
	var line: String = _tr(StringName("DEBRIEF_WORDS_" + _mood(debrief)))
	var missing: PackedStringArray = _untrained_roles(debrief)
	if not missing.is_empty():
		line += " " + _tr(&"DEBRIEF_WORDS_UNTRAINED").format({"roles": ", ".join(missing)})
	return line


static func _mood(debrief: DebriefRules.Debrief) -> String:
	if count_dead(debrief) > 0:
		return "DEAD"
	if is_turned_back(debrief):
		return "TURNED_BACK"
	if debrief.outcome != DebriefRules.Outcome.SUCCESS:
		return NAMES[debrief.outcome]
	if count_hurt(debrief) > 0:
		return "HURT"
	return "SLOW" if _days(debrief).any(DebriefDayText.is_failed) else "WELL"


## The professions of the checks that failed with nobody trained for them, without repeats.
static func _untrained_roles(debrief: DebriefRules.Debrief) -> PackedStringArray:
	var found: PackedStringArray = []
	for day: Dictionary in _days(debrief):
		if not DebriefDayText.is_failed(day) or day.get("untrained", false) != true:
			continue
		var def: FieldEventDef = FieldEvents.find(StringName(str(day["event_id"])))
		var role: String = PersonnelText.role_name(def.role)
		if not role in found:
			found.append(role)
	return found


static func _why_failed(debrief: DebriefRules.Debrief) -> String:
	var days: Array[Dictionary] = _days(debrief)
	for index: int in days.size():
		if days[index].get("outcome") == ExpeditionState.DAY_WASTED:
			var fields: Dictionary = {"n": index + 1, "event": DebriefDayText.event(days[index])}
			return _tr(&"DEBRIEF_WHY_FAILED").format(fields)
	return _tr(&"DEBRIEF_VERDICT_FAILED")


static func _why_turned_back(debrief: DebriefRules.Debrief) -> String:
	var lines: PackedStringArray = []
	for condition: KitDef.Condition in _conditions(debrief):
		var condition_name: String = KitDef.Condition.keys()[condition]
		lines.append(_tr(StringName("DEBRIEF_WHY_" + condition_name)))
	return _tr(&"RECORD_TRIP_TURNED_BACK") if lines.is_empty() else " ".join(lines)


## The conditions that turned the team back; none on a page saved before they were kept.
static func _conditions(debrief: DebriefRules.Debrief) -> Array[KitDef.Condition]:
	var found: Array[KitDef.Condition] = []
	for day: Dictionary in _days(debrief):
		var saved: Variant = day.get("conditions", [])
		var values: Array = saved if saved is Array else []
		for value: Variant in values:
			var index: int = type_convert(value, TYPE_INT)
			if index >= 0 and index < KitDef.Condition.size():
				found.append(index as KitDef.Condition)
	return found


static func _days(debrief: DebriefRules.Debrief) -> Array[Dictionary]:
	if debrief.page == null:
		return []
	return debrief.page.days


## [param key] with the count [param n], or its _ONE form.
static func _count(key: StringName, n: int) -> String:
	return _tr(StringName(String(key) + "_ONE") if n == 1 else key).format({"n": n})


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
