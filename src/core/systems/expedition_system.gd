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
	if plan.is_at_ring() or plan.mode == ExpeditionState.Mode.MISSING:
		_tick_waiting(state, plan)
		return
	if plan.mode == ExpeditionState.Mode.AWAY and plan.coming_home:
		TeamReturn.start(state, plan)
		return
	if _turned_back(state, plan):
		TeamReturn.start(state, plan)
		return
	if state.clock.tick - plan.departed_tick >= FirstMeeting.WALK_TICKS:
		FirstMeeting.ring(state, plan.world_id, plan.purpose, plan.number)
	_tick_day(state, plan)
	if plan.mode != ExpeditionState.Mode.AWAY or state.clock.tick < plan.next_day_end_tick():
		return
	if state.gate.mode == GateState.RingMode.LOCKED or not _is_quiet(state):
		return
	if plan.trouble != null:
		FieldTrouble.land(state, plan)
	var result: String = plan.today
	plan.today = ""
	plan.day_results.append(result)
	if result == ExpeditionState.DAY_MISSED:
		ExpeditionRescue.miss(state)
	elif plan.day_results.size() >= plan.days() or plan.recalled:
		TeamReturn.start(state, plan)


## A team at the far Ring to come home, or one in trouble with its rescue window open.
func _tick_waiting(state: GameState, plan: ExpeditionState) -> void:
	if plan.is_at_ring():
		TeamReturn.tick(state, plan)
	else:
		ExpeditionRescue.tick(state, state.random.stream(ID))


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


## True when no call rings and no raid holds the Ring.
static func _is_quiet(state: GameState) -> bool:
	return not state.gate.has_incoming() and not IncomingCalls.is_jammed(state)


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
