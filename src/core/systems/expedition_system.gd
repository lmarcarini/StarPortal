class_name ExpeditionSystem
extends SimSystem
## Runs every team out each tick, after GateSystem and ProbeSystem, one at a time in the Ring's
## queue order (ExpeditionsState.queue: teams in trouble first, then the earliest due; M10-02), each
## as ExpeditionsState.acting so the rules it calls read that team
## (docs/content/m3-beyond-the-ring.md section 4; m10-many-teams.md section 2): every 24 hours from
## departure a field day ends, silently, with the result of the event that happened during it
## (FieldTrouble, ExpeditionFieldDay): a team talks to the base only through
## an open gate (TeamContactRules, interface-rethink.md section 4). The last day is the return, at
## departure plus the purpose's days; Recall team or Come home now makes the return come at once. A
## day due while CAIRN's wormhole is open (to any world) or a call waits on it comes when it is
## free: the team waits for the Ring, and once one team comes home through it the next waits again.
## A day whose result is ExpeditionState.DAY_MISSED (a field event's worst setback) leaves the team
## in trouble: it calls the base (ExpeditionRescue.miss) and the rescue window runs until it is home
## or lost. On return the team brings back what ExpeditionReturns gives (nothing when recalled
## before its last day) and goes back to the rooms it kept; its trip page closes (TripPages) with
## everything it brought (TripFinds), the plan clears, and its leader calls when something
## important came home (FindCall). A Contact team's leader calls about people met for the first
## time while the Ring is open to their world, or else on coming home (FirstMeeting).
## A team met by an Extreme condition its kits do not cover turns
## back in the tick after it departs (ExpeditionFieldDay.turn_back; M13-02). Events: team_sent
## (SendTeamCommand) and team_returned(world id, purpose, success, team names),
## prologue_completed(world id) once at the first return (section 1), and ExpeditionRescue's.
## Bible: docs/content/m3-beyond-the-ring.md section 4

## Id of the system and of its random stream.
const ID: StringName = &"expedition"
## Event posted when the team comes home.
const RETURNED_EVENT: StringName = &"team_returned"
## Event posted once, at the first team's first return home (not a rescue): the Prologue ends.
const PROLOGUE_EVENT: StringName = &"prologue_completed"
## Flag set (true) once the Prologue has ended.
const PROLOGUE_FLAG: StringName = &"prologue_complete"

## Resolves a field day: (state, day, rng) -> an ExpeditionState.DAY_RESULTS entry. Tests may
## replace it; the game uses ExpeditionFieldDay.resolve.
var resolve_day: Callable = ExpeditionFieldDay.resolve


## Returns &"expedition".
func get_id() -> StringName:
	return ID


## Runs each team out, in queue order (see the class description).
func tick(state: GameState) -> void:
	for plan: ExpeditionState in state.expeditions.queue():
		state.expeditions.acting = plan
		_tick_team(state, plan)
	state.expeditions.acting = null


## Runs out the time of the critical members of [param plan] (CriticalRules), then runs its rescue
## window, or ends its field day due by now (once CAIRN's
## wormhole is closed), then checks in, returns the team, or misses the check-in.
func _tick_team(state: GameState, plan: ExpeditionState) -> void:
	if CriticalRules.comes_home(state, plan):
		FieldTrouble.leave_it(state, plan)
		plan.coming_home = true
	if not plan.coming_home and not CriticalRules.tick(state, plan):
		ExpeditionRescue.lose_team(state, ExpeditionRescue.LOST_NO_ANSWER)
		return
	if plan.mode == ExpeditionState.Mode.MISSING:
		ExpeditionRescue.tick(state, state.random.stream(ID))
		return
	if plan.mode == ExpeditionState.Mode.AWAY and plan.coming_home:
		_return(state, state.random.stream(ID))
		return
	if _turned_back(state, plan):
		_return(state, state.random.stream(ID))
		return
	if state.clock.tick - plan.departed_tick >= FirstMeeting.WALK_TICKS:
		FirstMeeting.ring(state, plan.world_id, plan.purpose, plan.number)
	_tick_day(state, plan)
	if plan.mode != ExpeditionState.Mode.AWAY or state.clock.tick < plan.next_day_end_tick():
		return
	if state.gate.mode == GateState.RingMode.LOCKED or state.gate.has_incoming():
		return
	if plan.trouble != null:
		FieldTrouble.land(state, plan)
	var result: String = plan.today
	plan.today = ""
	plan.day_results.append(result)
	if result == ExpeditionState.DAY_MISSED:
		ExpeditionRescue.miss(state)
	elif plan.day_results.size() >= plan.days() or plan.recalled:
		_return(state, state.random.stream(ID))


## The event of the day [param plan]'s team is in happens when it is due, and a setback that waits
## goes on (FieldTrouble).
func _tick_day(state: GameState, plan: ExpeditionState) -> void:
	if FieldTrouble.is_due(state, plan):
		var rng: RandomNumberGenerator = state.random.stream(ID)
		plan.today = resolve_day.call(state, plan.day_results.size(), rng)
	FieldTrouble.tick(state, plan)


## True when the team just through the Ring met an Extreme condition its kits do not cover and
## turns back at once (ExpeditionFieldDay.turn_back; checked in the tick after it departs).
func _turned_back(state: GameState, plan: ExpeditionState) -> bool:
	if plan.mode != ExpeditionState.Mode.AWAY or not plan.day_results.is_empty():
		return false
	if state.clock.tick - plan.departed_tick > 1:
		return false
	return ExpeditionFieldDay.turn_back(state)


func _return(state: GameState, rng: RandomNumberGenerator) -> void:
	var plan: ExpeditionState = state.expedition
	var world_id: StringName = plan.world_id
	var purpose: int = plan.purpose
	var team: Array[String] = team_names(state)
	var success: bool = false
	var found: Array[StringName] = []
	var added: Dictionary = {}
	var had: TripFinds.Before = TripFinds.before(state, world_id)
	var page: TripPage = TripPages.open_page(state, plan.number)
	var scripted: bool = plan.scripted
	var number: int = plan.number
	if plan.day_results.size() >= plan.days():
		success = ExpeditionReturns.apply(state, rng, found, added)
		SpecimenRules.add(state, world_id)
	var early: bool = plan.coming_home
	var days: int = plan.day_results.size()
	var brought: Array[Dictionary] = TripFinds.since(state, world_id, had)
	if page != null:
		page.brought = brought
	TripPages.close(state, plan, _page_outcome(success, early), added)
	CriticalRules.remove(state, CriticalRules.dead(state, plan), world_id)
	plan.clear()
	TeamContactRules.open_return(state, world_id)
	state.events.post(RETURNED_EVENT, [world_id, purpose, success, team])
	var summary: Dictionary = {
		"purpose": purpose,
		"success": success,
		"early": early,
		"team": team,
		"days": days,
		"specimens": _specimens(brought),
		"found": found,
	}
	state.events.post(&"team_debrief", [world_id, summary])
	var met: bool = success and FirstMeeting.ring(state, world_id, purpose, number)
	if not scripted and not met:
		FindCall.ring(state, page)
	if state.flags.get(PROLOGUE_FLAG, false) != true:
		state.flags[PROLOGUE_FLAG] = true
		state.events.post(PROLOGUE_EVENT, [world_id])


## The trip page's outcome of a return: "early" when called home, else "success" or "failed".
static func _page_outcome(success: bool, early: bool) -> String:
	if early:
		return "early"
	return "success" if success else "failed"


## How many specimens are among [param brought].
static func _specimens(brought: Array[Dictionary]) -> int:
	var count: int = 0
	for find: Dictionary in TripFinds.of_kind(brought, TripFinds.SPECIMENS):
		count += type_convert(find["n"], TYPE_INT)
	return count


## The names of the living of [param state]'s team, leader first.
static func team_names(state: GameState) -> Array[String]:
	var names: Array[String] = []
	for person: PersonState in TeamHealth.living(state, state.expedition):
		names.append(person.name)
	return names


## (light, serious) injuries among [param state]'s team.
static func injuries(state: GameState) -> Vector2i:
	var counts := Vector2i.ZERO
	for person_id: StringName in state.expedition.member_ids():
		var person: PersonState = state.staff.find_person(person_id)
		if person == null:
			continue
		if person.injury == PersonState.Injury.LIGHT:
			counts.x += 1
		elif person.injury >= PersonState.Injury.SERIOUS:
			counts.y += 1
	return counts
