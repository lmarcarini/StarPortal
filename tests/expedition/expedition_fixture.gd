extends RefCounted
## Test fixture for expeditions: the probe fixture's game with Expeditions unlocked, two hired
## soldiers on base (add_soldiers()), the open world Probed, and a simulation with the power, gate,
## probe, expedition and staff care systems. team() picks four of the start crew; survey() and
## recover() send them as a Scientific trip (a scientist leads) and as a Salvage of the anchor
## (an engineer leads) through the open wormhole (M9).
## Bible: docs/content/m3-beyond-the-ring.md section 4; docs/content/m9-expeditions-first.md

const ProbeFixture := preload("res://tests/gate/probe_fixture.gd")

const WORLD_ID: StringName = ProbeFixture.WORLD_ID
const ANCHOR_ID: StringName = ProbeFixture.ANCHOR_ID
const DAY: int = TimeMath.TICKS_PER_DAY


## Returns a paused game, Expeditions unlocked, two soldiers on base, the open world Probed.
static func state() -> GameState:
	var game: GameState = ProbeFixture.state()
	ExpeditionUnlock.unlock(game)
	add_soldiers(game)
	game.worlds.statuses[WORLD_ID] = WorldsState.WorldStatus.PROBED
	# Only people who work in no room can go (owner playtest 2026-12-17); the analyst stays in the
	# Control Room, or the Ring could not dial (owner, 2027-01-01).
	for person: PersonState in game.staff.people:
		if person.role != StartingStaff.ANALYST:
			person.room_id = &""
	game.events.drain()
	return game


## Puts two hired soldiers of skill 3 on [param game]'s base, Unassigned.
static func add_soldiers(game: GameState) -> void:
	for display_name: String in ["Maj. Ruth Adair", "Sgt Owen Hale"]:
		var person := PersonState.new()
		person.name = display_name
		person.role = StartingStaff.SOLDIER
		person.skill = 3
		person.salary_k = StaffRules.salary_for_skill(game.balance, person.skill)
		person.arrives_tick = game.clock.tick
		game.staff.add_person(person)


## Returns a Simulation over [param game] with the systems an expedition needs. Field days pass
## without incident unless [param field_events] (then ExpeditionFieldDay draws and rolls them).
static func simulation(game: GameState, field_events: bool = false) -> Simulation:
	var expedition := ExpeditionSystem.new()
	if not field_events:
		expedition.resolve_day = func(_s: GameState, _d: int, _r: RandomNumberGenerator) -> String:
			return ExpeditionState.DAY_OK
	var systems: Array[SimSystem] = [
		PowerSystem.new(game.balance),
		GateSystem.new(),
		MissionOrderSystem.new(),
		ProbeSystem.new(),
		expedition,
		StaffCareSystem.new(),
	]
	return Simulation.new(game, systems)


## The first person of [param role] in [param game] not in [param taken].
static func person_of(game: GameState, role: StringName, taken: Array = []) -> PersonState:
	for person: PersonState in game.staff.people:
		if person.role == role and not person.id in taken:
			return person
	return null


## A valid team of four led by [param leader_role]: then an engineer, a scientist, a
## soldier and a second scientist, skipping the leader's own pick.
static func team(
	game: GameState, leader_role: StringName = StartingStaff.SCIENTIST, target: StringName = &""
) -> TeamPick:
	var leader: PersonState = person_of(game, leader_role)
	var taken: Array = [leader.id]
	var others: Array[StringName] = []
	for role: StringName in [
		StartingStaff.ENGINEER,
		StartingStaff.SCIENTIST,
		StartingStaff.SOLDIER,
		StartingStaff.SCIENTIST
	]:
		var person: PersonState = person_of(game, role, taken)
		if person != null and others.size() < 3:
			others.append(person.id)
			taken.append(person.id)
	return TeamPick.create(leader.id, others, target)


## Sends team() on a Scientific trip (the old Survey) through the open wormhole.
static func survey(game: GameState) -> SendTeamCommand:
	return SendTeamCommand.create(team(game))


## Sends an engineer-led team() to Salvage the anchor (the old Recover).
static func recover(game: GameState) -> SendTeamCommand:
	return SendTeamCommand.create(team(game, StartingStaff.ENGINEER, ANCHOR_ID))


## Puts [param game]'s expedition straight on a trip of [param purpose] to [param world]
## (target [param target]) with team(), AWAY from now (for tests that set the state by hand).
static func set_trip(
	game: GameState, purpose: ExpeditionState.Purpose, world: StringName, target: StringName = &""
) -> void:
	var role: StringName = StartingStaff.SCIENTIST
	for key: StringName in PurposeRules.BY_ROLE:
		if PurposeRules.BY_ROLE[key] == purpose:
			role = key
	var plan: ExpeditionState = game.expedition
	plan.depart(team(game, role, target), world, purpose, game.clock.tick)
	if plan.number == 0:
		plan.number = game.expeditions.take_number()


## Advances [param simulation] [param ticks] ticks.
static func advance(simulation: Simulation, ticks: int) -> void:
	for index: int in ticks:
		simulation.advance_tick()
