class_name ResearchSpeed
extends RefCounted
## Pure progress rules of one research bench (docs/content/research-and-progression.md
## section 3): a building works while it is built and on and has staff of its own field
## present; its speed is max(25%, their total skill ÷ 6), at most 200%, with the
## research_speed_pct modifier. No staff, no progress. The listed hours are the time for a
## standard crew (total skill 6, 100%). The player reads work in research points (owner,
## 2026-12-27): one point is one tick of a standard crew's work, so a building's output is 10
## points an hour for each point of skill, and it falls to nothing when its staff rest,
## or to a weak 10 with Automated instruments (E36; owner, 2026-12-28).
## Bible: docs/content/research-and-progression.md section 3,
## docs/content/m26-staff-and-money.md section 3

## Speed is counted in 1 / SPEED_DENOMINATOR of the standard crew's (one skill point = 2).
const SPEED_DENOMINATOR: int = 12
## Speed per skill point, in twelfths (skill ÷ 6).
const SPEED_PER_SKILL: int = 2
## Slowest speed with any staff present, in twelfths (25%).
const MIN_SPEED: int = 3
## Fastest speed, in twelfths (200%).
const MAX_SPEED: int = 24
## Speed while the staff rest, with Automated instruments, in twelfths (10 points an hour).
const RESTING_SPEED: int = 2


## Total skill of [param room]'s present staff of its own field (on or off), Base lean
## counting one more (LeanRules.room_skill()).
static func skill(state: GameState, room: RoomState) -> int:
	var def: RoomDef = state.room_defs.get(room.def_id)
	if def == null:
		return 0
	var total: int = 0
	for person: PersonState in StaffRules.working(state, room):
		if person.role == def.staff_role:
			total += LeanRules.room_skill(person)
	return total


## Speed of [param room] from [param total_skill] in twelfths: 0 with no staff, else
## between MIN_SPEED and MAX_SPEED, with the modifier.
static func from_skill(state: GameState, total_skill: int) -> int:
	if total_skill <= 0:
		return 0
	var base: int = clampi(SPEED_PER_SKILL * total_skill, MIN_SPEED, MAX_SPEED)
	var percent: int = ModifierRules.total(state, &"research_speed_pct")
	return maxi(1, base * (100 + percent) / 100)


## Speed of [param room] now in twelfths: 0 while it is off or has no staff of its field; the
## instruments' while its staff rest.
static func speed(state: GameState, room: RoomState) -> int:
	var def: RoomDef = state.room_defs.get(room.def_id)
	if def == null or not PowerRules.is_running(room, def):
		return 0
	return _crew_speed(state, room)


## Speed the staff of [param room] give in twelfths, on or off: RESTING_SPEED when nobody is at
## work because they rest and research has Automated instruments.
static func _crew_speed(state: GameState, room: RoomState) -> int:
	var working: int = from_skill(state, skill(state, room))
	if working > 0 or not ResearchPerks.has(state, ResearchPerks.AUTOMATED_INSTRUMENTS):
		return working
	return RESTING_SPEED if ResearchPause.is_crew_resting(state, room) else 0


## Speed of [param room] as a whole percentage (0 to 200).
static func percent(state: GameState, room: RoomState) -> int:
	return speed(state, room) * 100 / SPEED_DENOMINATOR


## Research points an hour at [param rate], a speed in twelfths (60 for the standard crew).
static func points_at(rate: int) -> int:
	return rate * ResearchRules.TICKS_PER_HOUR / SPEED_DENOMINATOR


## Research points an hour [param room] puts out now: 0 while nobody works there.
static func points_per_hour(state: GameState, room: RoomState) -> int:
	return points_at(speed(state, room))


## Ticks of work [param room]'s project gets on the current tick (RateSteps: exact across saves).
static func step(state: GameState, room: RoomState) -> int:
	var rate: int = speed(state, room)
	if rate <= 0:
		return 0
	return RateSteps.step(state.clock.tick, rate, SPEED_DENOMINATOR)


## Share of [param room]'s running project done, 0.0 to 1.0; 0.0 when none runs.
static func progress(state: GameState, room_id: StringName) -> float:
	var bench: ResearchBench = state.research.bench_of(room_id)
	if bench == null or not bench.is_running():
		return 0.0
	var def: ResearchDef = state.research_defs.get(bench.active)
	if def == null:
		return 0.0
	return clampf(float(bench.ticks_done) / float(ResearchRules.total_ticks(def)), 0.0, 1.0)


## Clock ticks until the permit desk's project is done; 0 when none runs.
static func permit_ticks_left(state: GameState) -> int:
	var desk: ResearchBench = state.research.bench_of(ResearchRules.PERMIT_DESK)
	if desk == null or not desk.is_running():
		return 0
	var def: ResearchDef = state.research_defs.get(desk.active)
	return 0 if def == null else maxi(0, ResearchRules.total_ticks(def) - desk.ticks_done)


## Clock ticks until [param room]'s project finishes at its current speed (or, while it is
## off, at the speed its staff would give); -1 when it would never finish (no staff), 0
## when none runs.
static func ticks_left(state: GameState, room: RoomState) -> int:
	var bench: ResearchBench = state.research.bench_of(room.id)
	if bench == null or not bench.is_running():
		return 0
	var def: ResearchDef = state.research_defs.get(bench.active)
	if def == null:
		return 0
	var rate: int = _crew_speed(state, room)
	if rate <= 0:
		return -1
	var left: int = maxi(0, ResearchRules.total_ticks(def) - bench.ticks_done)
	return RateSteps.ticks_to(left, state.clock.tick, rate, SPEED_DENOMINATOR)
