class_name ClassicStart
extends RefCounted
## The new game as it was before M14-01, for the many tests that predate the fresh base: the
## Drone bay built, the Power Plant on, no Quarters (the Control Room's beds are gone, so the
## fresh Quarters is dropped and tests that need beds add their own), the five-person crew and
## the Ring radio fitted (it was no project then). It also keeps the 36 × 20 level and the room
## places from before the starting base shrank (2026-12-27), which many tests build on.
## Bible: docs/content/location-record.md section 1

## Cells of a level before the starting base shrank.
const GRID_SIZE: Vector2i = Vector2i(36, 20)
## Row of the corridor spine on that level.
const SPINE_ROW: int = 10
## The pre-built rooms on Level 1, as StartingBase.ROOMS entries, without the Quarters.
const ROOMS: Array = [
	[&"room_gate", Vector2i(14, 2)],
	[&"room_control", Vector2i(15, 11)],
	[&"room_power_plant", Vector2i(6, 11)],
]

## Name of the analyst add_operator() adds.
const OPERATOR: String = "Test Operator"
## The crew the game started with before M14-01, as StartingStaff.CREW entries.
const CREW: Array = [
	["Dr Ana Ferreira", StartingStaff.SCIENTIST, 3, false, "female"],
	["Dr Tom Okafor", StartingStaff.SCIENTIST, 3, false, "male"],
	["Sgt Lena Brandt", StartingStaff.ENGINEER, 3, false, "female"],
	["Cpl Raul Mendes", StartingStaff.ENGINEER, 2, false, "male"],
	["Mira Kovacs", StartingStaff.ANALYST, 3, true, "female"],
]


## The pre-M14-01 base for [param balance].
static func base(balance: BalanceConfig) -> BaseState:
	var result: BaseState = roomy_base(balance)
	for room: RoomState in result.rooms:
		if room.def_id == StartingBase.GATE_ROOM_DEF:
			var bay := InstallationState.new()
			bay.def = DroneRules.BAY_DEF
			room.installations.append(bay)
	return result


## The three pre-built rooms and the spine on the old 36 × 20 level, all switched on.
static func roomy_base(balance: BalanceConfig) -> BaseState:
	var result := BaseState.new()
	result.grid_size = GRID_SIZE
	for index: int in maxi(1, balance.starting_levels):
		result.levels.append(LevelState.new())
	for entry: Array in ROOMS:
		var def_id: StringName = entry[0]
		var origin: Vector2i = entry[1]
		result.add_room(def_id, StartingBase.START_LEVEL, origin)
	result.next_room_number += 1  # The old base's Quarters took a number.
	for column: int in GRID_SIZE.x:
		result.add_room(
			StartingBase.CORRIDOR_DEF, StartingBase.START_LEVEL, Vector2i(column, SPINE_ROW)
		)
	for room: RoomState in result.rooms:
		room.doors_pending = true
	return result


## GameState.new_game() with the pre-M14-01 base and crew.
static func new_game(base_seed: int, balance: BalanceConfig = null) -> GameState:
	var state: GameState = GameState.new_game(base_seed, balance)
	var rules: BalanceConfig = balance if balance != null else BalanceConfig.new()
	state.base = base(rules)
	state.staff = StartingStaff.build(state.base, rules, CREW)
	state.flags.erase(PlantHold.FLAG)
	state.flags[ResearchPerks.RING_RADIO] = true
	return state


## Adds a skill 1 analyst who stays in [param state]'s Control Room, so the Ring can dial while
## the crew's own analyst leads teams (ControlRoomRules). Returns them.
static func add_operator(state: GameState) -> PersonState:
	var person := PersonState.new()
	person.name = OPERATOR
	person.role = StartingStaff.ANALYST
	person.skill = 1
	person.salary_k = StaffRules.salary_for_skill(BalanceConfig.new(), person.skill)
	person.room_id = ControlRoomRules.room(state).id
	state.staff.add_person(person)
	return person


## Makes the next shell's new game start from the pre-M14-01 base (GameStart.new_game_factory;
## the shell's start clears it).
static func use_in_shell() -> void:
	GameStart.new_game_factory = ClassicStart.new_game


## Gives [param state]'s own copy of the Control Room def the six beds it had before M14-01
## (the shared def is left alone), for flows that hire into the classic crew's base.
static func restore_beds(state: GameState) -> void:
	var def: RoomDef = state.room_defs.get(&"room_control")
	if def == null:
		return
	var copy: RoomDef = def.duplicate() as RoomDef
	copy.beds = 6
	state.room_defs[&"room_control"] = copy
