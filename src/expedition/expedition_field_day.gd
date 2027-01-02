class_name ExpeditionFieldDay
extends RefCounted
## One field day of the team away (docs/content/m3-beyond-the-ring.md section 4, Risk model): one
## field event, drawn from FieldEvents by the world's real threat categories, resolves during the
## day (FieldTrouble says when); its result counts at the day's end. The team's best person of the
## category's lead profession rolls, or anyone at skill 0 without one (FieldCheck), the others of
## it backing up (+5% each, M10-07); on a Survey trip soldier checks are 1 easier (M9). Success
## gives the event's finding or nothing bad; failure its setback: a wasted day, a light or serious
## injury to the roller (a medic on the team turns a serious one into a light one; on a Contact
## mission every injury is one step lighter again, a light one becoming a lost day; CriticalRules
## says when a serious one is critical), or a missed check-in. A setback FieldTrouble.is_held()
## waits (HeldTrouble) until land(). Posts field_event_resolved(world id, event id, outcome, roller
## name) with outcome "finding" or a setback name (FieldEventDef.SETBACK_NAMES). Passed or failed,
## the event confirms its category in the world's report with the event's reason
## (WorldProgress.confirm_category), and the day goes on the trip's page (TripPages). Call only
## from SimSystem.tick().
## The conditions of the world (M13-02, LoadoutRules): a Harsh one the team's kits do not cover
## makes the checks of its category 1 harder; turn_back() sends a team home at once, unhurt, from a
## world with an Extreme one it is not covered for, confirming the condition in the record.
## Bible: docs/content/m3-beyond-the-ring.md section 4; location-record.md sections 3 and 4;
## act1-locations.md section 3

## Event posted for each field event resolved.
const EVENT: StringName = &"field_event_resolved"
## Outcome of a passed check.
const FINDING: String = "finding"
## Difficulty taken off soldier checks on a Survey trip.
const SURVEY_EASE: int = 1


## The result (an ExpeditionState.DAY_RESULTS entry) of field day [param _day] (0-based) of
## [param state]'s expedition, drawn with [param rng], the expedition's seeded
## generator; "" when it went wrong and the setback waits in ExpeditionState.trouble.
static func resolve(state: GameState, _day: int, rng: RandomNumberGenerator) -> String:
	var plan: ExpeditionState = state.expedition
	var facts: WorldFacts = ExpeditionRules.risk_facts(state)
	if facts == null:
		return ExpeditionState.DAY_OK
	var def: FieldEventDef = FieldEvents.draw(plan.purpose, facts, rng)
	if def == null:
		TripPages.add_day(state, plan, &"", TripPages.QUIET, "")
		return ExpeditionState.DAY_OK
	var members: Array[PersonState] = TeamHealth.living(state, plan)
	var roller: PersonState = FieldCheck.roller(members, def.role)
	var skill: int = FieldCheck.skill_of(roller) + ModifierRules.total(state, &"field_check_bonus")
	var backups: int = FieldCheck.backups(members, def.role, roller)
	var lowest: int = FieldCheck.MIN_PERCENT
	if roller == null:
		roller = FieldCheck.stand_in(members, rng)
		lowest = FieldCheck.UNTRAINED_MIN_PERCENT
	var hardness: int = difficulty(state, plan, def, facts)
	var percent: int = FieldCheck.for_trip(
		plan, FieldCheck.chance(skill, hardness, backups, lowest)
	)
	var setback: FieldEventDef.Setback = XenoPerks.field_injury(state, def.setback)
	var trouble: HeldTrouble = HeldTrouble.create(def.id, setback, roller)
	trouble.chance = percent
	if FieldCheck.succeeds(rng.randi_range(0, 99), percent):
		return _finish(state, trouble, roller, FINDING)
	if FieldTrouble.is_held(state, plan, softened(setback, members, plan.purpose)):
		FieldTrouble.hold(state, plan, trouble)
		return ""
	return land(state, trouble)


## The team takes the risk with [param trouble]: its check is rolled once more at the same chance
## with [param rng]. Passed, the day gives its finding; failed, the setback lands. Returns the day's
## result.
static func risk(state: GameState, trouble: HeldTrouble, rng: RandomNumberGenerator) -> String:
	if not FieldCheck.succeeds(rng.randi_range(0, 99), risk_percent(trouble)):
		return land(state, trouble)
	return _finish(state, trouble, state.staff.find_person(trouble.roller_id), FINDING)


## The chance, in percent, that taking the risk with [param trouble] works: the check's own, or the
## lowest there is when that is unknown.
static func risk_percent(trouble: HeldTrouble) -> int:
	return trouble.chance if trouble.chance >= 0 else FieldCheck.MIN_PERCENT


## The setback of [param trouble] lands on [param state]'s expedition; returns the day's result.
static func land(state: GameState, trouble: HeldTrouble) -> String:
	var roller: PersonState = state.staff.find_person(trouble.roller_id)
	var plan: ExpeditionState = state.expedition
	var members: Array[PersonState] = TeamHealth.living(state, plan)
	var setback: FieldEventDef.Setback = softened(trouble.setback, members, plan.purpose)
	var facts: WorldFacts = ExpeditionRules.risk_facts(state)
	var is_serious: bool = roller != null and setback == FieldEventDef.Setback.SERIOUS
	if is_serious and CriticalRules.turns_critical(roller, facts):
		InjuryRules.injure(roller, PersonState.Injury.CRITICAL)
		if TeamHealth.tracks(state):
			state.events.post(FieldTrouble.EVENT, [plan.world_id])
		return _finish(state, trouble, roller, CriticalRules.OUTCOME)
	var outcome: String = _apply_setback(trouble.setback, roller, members, plan.purpose)
	return _finish(state, trouble, roller, outcome)


## Reports that the event of [param check] ended in [param outcome] for [param roller] (null for no
## one): the event, the trip's page with the check's chance, and the world's report. Returns the
## day's result.
static func _finish(
	state: GameState, check: HeldTrouble, roller: PersonState, outcome: String
) -> String:
	var def: FieldEventDef = FieldEvents.find(check.event_id)
	var plan: ExpeditionState = state.expedition
	var person_name: String = "" if roller == null else roller.name
	state.events.post(EVENT, [plan.world_id, def.id, outcome, person_name])
	TripPages.add_day(state, plan, def.id, outcome, person_name)
	if check.chance >= 0:
		TripPages.note_day(state, plan, "chance", check.chance)
	WorldProgress.confirm_category(
		state, plan.world_id, def.category, StringName(def.text_key("REASON"))
	)
	return _day_result(outcome)


## The difficulty of [param def] on a world of [param facts] for [param plan]'s trip: the
## section 4 difficulty, 1 easier for a soldier check on a Survey trip, 1 harder in a Harsh
## condition the kits leave uncovered.
static func difficulty(
	state: GameState, plan: ExpeditionState, def: FieldEventDef, facts: WorldFacts
) -> int:
	var result: int = FieldCheck.difficulty(def, facts)
	var survey: bool = plan.purpose == ExpeditionState.Purpose.SURVEY
	if survey and def.role == StartingStaff.SOLDIER:
		result -= SURVEY_EASE
	return result + LoadoutRules.harsh_penalty(state, facts, plan.loadout, def.category)


## Turns the team of [param state] back when its world has an Extreme condition its kits do not
## cover (LoadoutRules.turned_back_by): each such condition is confirmed in the record, the trip
## page notes it, and the team is ordered home (a wasted day, nobody hurt). Returns true when it
## did. Call only from SimSystem.tick().
static func turn_back(state: GameState) -> bool:
	var plan: ExpeditionState = state.expedition
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, plan.world_id)
	if facts == null:
		return false
	var stopped: Array[KitDef.Condition] = LoadoutRules.turned_back_by(facts, plan.loadout)
	for condition: KitDef.Condition in stopped:
		var change := WorldProgress.FactChange.create(
			plan.world_id,
			ConditionRules.FACTS[condition],
			WorldReport.Confidence.GOOD,
			LoadoutRules.SOURCE
		)
		WorldProgress.raise_fact(state, change)
	if stopped.is_empty():
		return false
	TripPages.add_day(state, plan, &"", TripPages.TURNED_BACK, "")
	TripPages.note_day(state, plan, "conditions", Array(stopped))
	plan.day_results.append(ExpeditionState.DAY_WASTED)
	plan.coming_home = true
	return true


## [param setback] as it lands on a trip of [param purpose] with [param members]: a medic turns a
## serious injury into a light one; a Contact mission takes one more step off (serious to light,
## light to a lost day).
static func softened(
	setback: FieldEventDef.Setback, members: Array[PersonState], purpose: int
) -> FieldEventDef.Setback:
	if setback == FieldEventDef.Setback.SERIOUS and _has_medic(members):
		setback = FieldEventDef.Setback.LIGHT
	if purpose != ExpeditionState.Purpose.CONTACT:
		return setback
	match setback:
		FieldEventDef.Setback.SERIOUS:
			return FieldEventDef.Setback.LIGHT
		FieldEventDef.Setback.LIGHT:
			return FieldEventDef.Setback.WASTED
	return setback


## Applies [param setback] (softened()) to [param roller] (if any); returns the outcome name.
static func _apply_setback(
	setback: FieldEventDef.Setback, roller: PersonState, members: Array[PersonState], purpose: int
) -> String:
	setback = softened(setback, members, purpose)
	if roller != null and setback == FieldEventDef.Setback.LIGHT:
		InjuryRules.injure(roller, PersonState.Injury.LIGHT)
	elif roller != null and setback == FieldEventDef.Setback.SERIOUS:
		InjuryRules.injure(roller, PersonState.Injury.SERIOUS)
	return FieldEventDef.SETBACK_NAMES[setback]


static func _day_result(outcome: String) -> String:
	match outcome:
		"wasted":
			return ExpeditionState.DAY_WASTED
		"missed":
			return ExpeditionState.DAY_MISSED
	return ExpeditionState.DAY_OK


static func _has_medic(members: Array[PersonState]) -> bool:
	return members.any(func(p: PersonState) -> bool: return p.role == StartingStaff.MEDIC)
