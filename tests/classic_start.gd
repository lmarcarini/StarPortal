class_name ClassicStart
extends RefCounted
## The new game as it was before M14-01, for the many tests that predate the fresh base: the
## Drone bay built, the Power Plant on, no Quarters (the Control Room's beds are gone, so the
## fresh Quarters is dropped and tests that need beds add their own), the five-person crew and
## the Ring radio fitted (it was no project then).
## Bible: docs/content/location-record.md section 1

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
	var result: BaseState = StartingBase.build(balance)
	for index: int in range(result.rooms.size() - 1, -1, -1):
		if result.rooms[index].def_id == StartingBase.QUARTERS_DEF:
			result.rooms.remove_at(index)
	for room: RoomState in result.rooms:
		room.powered_on = true
		if room.def_id == StartingBase.GATE_ROOM_DEF:
			var bay := InstallationState.new()
			bay.def = DroneRules.BAY_DEF
			room.installations.append(bay)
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
