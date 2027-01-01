class_name SoakExpeditions
extends RefCounted
## The soak bot's expeditions, kept cheap: on an open wormhole with no team out,
## and at most once every TRIP_EVERY_TICKS, it sends a mixed team (M9-02: the leader's role and the
## team size turn with each send) to a Probed world where a field event can leave a team missing,
## at most MAX_SENDS times a run (targets() has the bot dial such worlds), or else an
## Archaeological one to copy a far log. While a team is missing it dials the team's world
## (rescue_address()) and, on a lock there, orders Come through and keeps the wormhole open until
## the team is through. Deterministic: no random draws.
## Bible: docs/content/m3-beyond-the-ring.md section 4 (Risk model; Missed check-in and rescue)

## Expedition outcomes the soak must see at least once (outcome_key()).
const OUTCOMES: Array[String] = [
	"field_event", "field_event:injury", "team_distress", "team_rescued"
]
## Most teams the bot sends in a run.
const MAX_SENDS: int = 20
## Most Archaeological teams the bot sends to copy far logs in a run (M9-04).
const MAX_DIGS: int = 60
## Least time between two departures, in ticks (four days): trips, and the reports they pay for,
## last all year, since the stipend alone does not cover the base's costs.
const TRIP_EVERY_TICKS: int = 5760
## Leader roles, in turn (a role with nobody free is skipped).
const LEADER_ROLES: Array[StringName] = [
	StartingStaff.SOLDIER,
	StartingStaff.SCIENTIST,
	StartingStaff.ENGINEER,
	StartingStaff.ANALYST,
	StartingStaff.MEDIC,
]

## Teams sent so far (the bot's own count, carried across reloads with the bot).
var sends: int = 0
## Archaeological teams sent to copy far logs so far.
var digs: int = 0
## Tick before which the bot sends nobody (TRIP_EVERY_TICKS after the last departure).
var _next_trip_tick: int = 0


## Submits at most one expedition command on [param simulation] (a hail with its order counts as
## one); true when it did or the team is coming through (the bot must not close the wormhole yet).
## It answers a team's call with Come through or Hold on and hails a team it holds a wormhole to
## (M4.9-11).
func work(simulation: Simulation) -> bool:
	var state: GameState = simulation.state
	var plan: ExpeditionState = state.expedition
	if _talk(simulation):
		return true
	if plan.mode == ExpeditionState.Mode.MISSING:
		return _rescue(simulation)
	if plan.mode != ExpeditionState.Mode.IDLE or state.clock.tick < _next_trip_tick:
		return false
	if (
		_turns_teams_back(state, state.gate.connected_world_id)
		or not (_send(simulation) or _dig(simulation))
	):
		return false
	_next_trip_tick = state.clock.tick + TRIP_EVERY_TICKS
	return true


## Sends a mixed team to a world worth it (_worth_sending()), at most MAX_SENDS times a run;
## true when it did.
func _send(simulation: Simulation) -> bool:
	var state: GameState = simulation.state
	if sends >= MAX_SENDS or not _worth_sending(state, state.gate.connected_world_id):
		return false
	var team: TeamPick = _team(state, sends)
	if team == null or not _try(simulation, SendTeamCommand.create(team)):
		return false
	sends += 1
	return true


## Sends an analyst-led Archaeological team to a world whose far log is not copied yet, with
## a scientist and a soldier when free (the wasting events roll on scientists), at most
## MAX_DIGS times a run; true when it did.
func _dig(simulation: Simulation) -> bool:
	var state: GameState = simulation.state
	if digs >= MAX_DIGS or state.worlds.is_log_copied(state.gate.connected_world_id):
		return false
	var analysts: Array[PersonState] = _fit(state, StartingStaff.ANALYST)
	if analysts.is_empty():
		return false
	var others: Array[StringName] = []
	for role: StringName in [StartingStaff.SCIENTIST, StartingStaff.SOLDIER]:
		var fit: Array[PersonState] = _fit(state, role)
		if not fit.is_empty():
			others.append(fit[0].id)
	if not _try(simulation, SendTeamCommand.create(TeamPick.create(analysts[0].id, others))):
		return false
	digs += 1
	return true


## Orders Come through (M9-06) when the base holds a wormhole to the missing team; true when it
## did or the team is already coming.
func _rescue(simulation: Simulation) -> bool:
	var state: GameState = simulation.state
	var plan: ExpeditionState = state.expedition
	if not ExpeditionRescue.is_open_to_team(state):
		return false
	var come: OrderTeamCommand = OrderTeamCommand.create(TeamContactRules.Order.COME_THROUGH)
	return plan.signal_tick >= 0 or _try(simulation, come)


## Hails a team AWAY it holds a wormhole to (a missing one is ordered through by _rescue; the hail
## conversation's answers are the orders, given by SoakStory like any conversation); true when it
## did. A team's call is answered and talked through by SoakStory too.
func _talk(simulation: Simulation) -> bool:
	var state: GameState = simulation.state
	var plan: ExpeditionState = state.expedition
	if TeamContactRules.is_team_call(state) or state.conversations.active != null:
		return false
	if plan.mode != ExpeditionState.Mode.AWAY:
		return false
	if not TeamContactRules.can_hail_team(state) or plan.heard_tick >= state.gate.lock_started_tick:
		return false
	return _try(simulation, HailTeamCommand.new())


## Of [param worlds], those to dial for the next trip: with one due and sends left, the worlds
## worth a mixed team, so that some teams go missing whatever the seed; all of them otherwise, or
## when none is worth it yet.
func targets(state: GameState, worlds: Array[StringName]) -> Array[StringName]:
	var is_idle: bool = state.expedition.mode == ExpeditionState.Mode.IDLE
	if sends >= MAX_SENDS or not is_idle or state.clock.tick < _next_trip_tick:
		return worlds
	var risky: Array[StringName] = worlds.filter(
		func(world_id: StringName) -> bool:
			return _worth_sending(state, world_id) and not _turns_teams_back(state, world_id)
	)
	return worlds if risky.is_empty() else risky


## The true address of the missing team's world, or null when no team is missing.
static func rescue_address(state: GameState) -> GateAddress:
	if state.expedition.mode != ExpeditionState.Mode.MISSING:
		return null
	return state.galaxy.address_of(state.expedition.world_id, state.galaxy.home().origin_glyph)


## The outcome a domain event counts as (OUTCOMES), or "" for other events.
static func outcome_key(event_name: StringName, args: Array) -> String:
	match event_name:
		ExpeditionFieldDay.EVENT:
			return (
				"field_event:injury"
				if str(args[2]) in ["light", "serious", "critical"]
				else "field_event"
			)
		&"team_distress", &"team_rescued":
			return String(event_name)
	return ""


static func _worth_sending(state: GameState, world_id: StringName) -> bool:
	if not ExpeditionUnlock.is_unlocked(state):
		return false
	if not state.worlds.has_reached(world_id, WorldsState.WorldStatus.PROBED):
		return false
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	return facts != null and _can_go_missing(facts)


## True when a field event on a world of [param facts] can end with the team missing.
static func _can_go_missing(facts: WorldFacts) -> bool:
	return FieldEvents.pool(ExpeditionState.Purpose.NONE, facts).any(
		func(def: FieldEventDef) -> bool: return def.setback == FieldEventDef.Setback.MISSED
	)


## True when an Extreme condition of [param world_id] sends a team straight home (M13-02): the
## bot packs no kits, so such a trip would only use up its sends.
static func _turns_teams_back(state: GameState, world_id: StringName) -> bool:
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, world_id)
	var no_kits: Array[StringName] = []
	return facts == null or not LoadoutRules.turned_back_by(facts, no_kits).is_empty()


## Mixed teams (M9-02): the leader's role turns through LEADER_ROLES (from the first with
## someone free) and the team size through 1 to 4 with [param sent]; null when nobody is free.
static func _team(state: GameState, sent: int) -> TeamPick:
	var leaders: Array[PersonState] = []
	for step: int in LEADER_ROLES.size():
		leaders = _fit(state, LEADER_ROLES[(sent + step) % LEADER_ROLES.size()])
		if not leaders.is_empty():
			break
	if leaders.is_empty():
		return null
	var others: Array[StringName] = []
	for person: PersonState in ExpeditionRules.free_people(state):
		if person.id != leaders[0].id and others.size() < sent % 4:
			others.append(person.id)
	return TeamPick.create(leaders[0].id, others)


static func _fit(state: GameState, role: StringName) -> Array[PersonState]:
	return state.staff.people.filter(
		func(p: PersonState) -> bool: return p.role == role and ExpeditionRules.is_free(state, p)
	)


static func _try(simulation: Simulation, command: Command) -> bool:
	if not command.validate(simulation.state).is_ok:
		return false
	return simulation.submit(command).is_ok
