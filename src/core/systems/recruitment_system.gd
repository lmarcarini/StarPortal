class_name RecruitmentSystem
extends SimSystem
## Recruitment over time (docs/content/m27-daily-rhythm.md section 3): at each daily
## settlement, candidates whose leave day has come leave the list; every
## three days, sooner with Fast-track (RecruitmentRules.is_arrival_day()),
## RecruitmentRules.candidates_per_arrival() candidates arrive:
## first a profession nobody on base or on the list has (RecruitmentRules.missing_role()),
## otherwise drawn with the system's own seeded stream (soldiers from the start; medics only
## from the Expeditions unlock, one arrival in four, m3-beyond-the-ring.md section 4), each
## replacing the oldest when the list is full, and leaving 12 days later. A change posts
## candidates_changed (no message, no Log line). Each hired person posts staff_arrived(person
## id) on the tick they arrive, which writes the Log line "Dr Ana Ferreira (Scientist, skill 4)
## has arrived.".
## Bible: docs/content/m27-daily-rhythm.md section 3, m26-staff-and-money.md section 2

## Id of the system and of its random stream.
const ID: StringName = &"recruitment"
## Most times a candidate is drawn again because someone already has the name.
const MAX_REDRAWS: int = 100

var _balance: BalanceConfig
var _roles: Array[RoleDef] = []
var _expedition_roles: Array[RoleDef] = []
var _names: StaffNameListDef


## Creates the system over [param balance], the [param roles] a drawn candidate may have
## (sorted by id here, so the draw does not depend on load order) and the name list
## [param names].
func _init(balance: BalanceConfig, roles: Array[RoleDef], names: StaffNameListDef) -> void:
	_balance = balance
	for role: RoleDef in roles:
		if role.id in RecruitmentRules.EXPEDITION_ROLES:
			_expedition_roles.append(role)
		else:
			_roles.append(role)
	var by_id: Callable = func(a: RoleDef, b: RoleDef) -> bool: return String(a.id) < String(b.id)
	_roles.sort_custom(by_id)
	_expedition_roles.sort_custom(by_id)
	_names = names


## Returns &"recruitment".
func get_id() -> StringName:
	return ID


## Posts staff_arrived for each person whose arrival tick is the one this tick moves the clock
## to, in roster order.
func tick(state: GameState) -> void:
	var next: int = state.clock.tick + 1
	for person: PersonState in state.staff.people:
		if person.arrives_tick == next:
			state.events.post(&"staff_arrived", [person.id])


## Removes the candidates leaving today, adds today's arrival (if any) and posts
## candidates_changed when the list changed.
func on_day(state: GameState) -> void:
	var day: int = TimeMath.day_index(state.clock.tick)
	var changed: bool = state.recruitment.remove_leaving(day) > 0
	if _names != null and RecruitmentRules.is_arrival_day(state, _balance, day):
		for index: int in RecruitmentRules.candidates_per_arrival(state, _balance):
			changed = _arrive(state, day) or changed
	if changed:
		state.events.post(&"candidates_changed", [])


func _arrive(state: GameState, day: int) -> bool:
	if _roles.is_empty():
		return false
	var rng: RandomNumberGenerator = state.random.stream(ID)
	if state.recruitment.candidates.size() >= RecruitmentRules.list_size(state, _balance):
		state.recruitment.remove_oldest()
	var role: RoleDef = _pick_role(state, rng)
	if role == null:
		return false
	var candidate: CandidateState = _draw_new_name(state, rng, role)
	RecruitmentRules.rate_candidate(
		candidate, rng, _balance, RecruitmentRules.skill_weights(state, _balance)
	)
	candidate.leaves_day = day + RecruitmentRules.STAY_DAYS
	state.recruitment.add_candidate(candidate)
	return true


## A candidate of [param role] whose name nobody on base or on the list has.
func _draw_new_name(state: GameState, rng: RandomNumberGenerator, role: RoleDef) -> CandidateState:
	var taken: Array[String] = []
	for person: PersonState in state.staff.people:
		taken.append(person.name)
	for listed: CandidateState in state.recruitment.candidates:
		taken.append(listed.name)
	var roles: Array[RoleDef] = _roles + _expedition_roles
	var drawn: CandidateState = RecruitmentRules.draw_candidate(rng, _balance, role, _names)
	for attempt: int in MAX_REDRAWS:
		if not StaffNames.is_taken(drawn.name, taken, roles):
			break
		drawn = RecruitmentRules.draw_candidate(rng, _balance, role, _names)
	return drawn


## A missing profession first (no draw), else the seeded draw.
func _pick_role(state: GameState, rng: RandomNumberGenerator) -> RoleDef:
	var list: Array[CandidateState] = state.recruitment.candidates
	var unlocked: bool = ExpeditionUnlock.is_unlocked(state)
	var eligible: Array[RoleDef] = _roles.duplicate()
	if unlocked:
		eligible.append_array(_expedition_roles)
	var missing: RoleDef = RecruitmentRules.missing_role(eligible, list, state.staff.people)
	if missing != null:
		return missing
	if unlocked:
		return RecruitmentRules.unlocked_arrival_role(rng, _roles, _expedition_roles, list)
	return RecruitmentRules.arrival_role(rng, _roles, list)
