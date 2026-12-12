class_name SwitchRoomCommand
extends Command
## The player switches a room on or off (docs/content/m2-base.md section 3). Instant and free.
## Switching on is refused when the room's draw would push allocation over supply. A Capacitor
## Bank switches the same way: on, it charges at its fixed rate (PowerRules.max_charge_mw());
## off, it charges nothing (owner, 2026-12-12: no charge-rate slider). Switching a
## plant off takes from charging first (docs/content/m26-staff-and-money.md section 3): it is
## refused when even zero charging would leave rooms without power ("Switch rooms off first");
## otherwise the charge rates come down, newest bank first, by just enough (PowerSystem.settle(),
## which posts supply_dropped()). The last running plant may go off too (owner playtest
## 2026-12-09): the base blacks out like the fresh start, every switchable room and the
## charging go off, and the plants are held (PlantHold) until the player starts one again.
## Posts power_allocation_changed() when applied.
## Bible: docs/content/m2-base.md section 3, docs/content/m26-staff-and-money.md section 3

## The command's stable type id.
const TYPE: StringName = &"switch_room"

## Id of the room to switch.
var room_id: StringName = &""
## True to switch on, false to switch off.
var on: bool = true


## Returns a command that switches room [param target] on when [param switch_on], else off.
static func create(target: StringName, switch_on: bool) -> SwitchRoomCommand:
	var command := SwitchRoomCommand.new()
	command.room_id = target
	command.on = switch_on
	return command


## Rebuilds a command from its to_dict() [param data]. Fails with &"malformed_command" when
## "room_id" is not a String or "on" not a bool.
static func from_dict(data: Dictionary) -> Result:
	var value: Variant = data.get("room_id")
	if not (value is String and data.get("on") is bool):
		return Result.fail(&"malformed_command", "%s needs room_id and on" % TYPE)
	var switch_on: bool = data["on"]
	return Result.ok(create(StringName(str(value)), switch_on))


## Returns &"switch_room".
func get_type() -> StringName:
	return TYPE


## Rejects an unknown room (&"unknown_room"), a site or a room coming down (&"not_built"), a
## room with no switch: always on, a lift, stairs or a corridor (&"no_switch"), and
## a change that would leave allocation above supply (&"no_spare_power"; for a plant, above
## supply even with charging at zero; never for the last running plant: it blacks out).
## Switching to the state the room is already in is accepted.
func validate(state: GameState) -> CommandResult:
	var room: RoomState = state.base.find_room(room_id)
	var def: RoomDef = null if room == null else state.room_defs.get(room.def_id)
	if def == null:
		return CommandResult.fail(&"unknown_room", String(room_id))
	if not PowerRules.is_standing(room):
		return CommandResult.fail(&"not_built")
	if PowerRules.is_bank(def):
		return _bank_check(state, room, def)
	return _room_check(state, room, def)


## The switch of a room that is not a bank: it must have one, be undamaged to go on, and fit.
func _room_check(state: GameState, room: RoomState, def: RoomDef) -> CommandResult:
	if not PowerRules.has_switch(def):
		return CommandResult.fail(&"no_switch")
	if on and room.damaged:
		return CommandResult.fail(&"damaged")
	if room.powered_on == on:
		return CommandResult.ok()
	return _power_check(state, def)


## The power rules of the switch: the change must fit the spare, except the last plant going
## off (a blackout).
func _power_check(state: GameState, def: RoomDef) -> CommandResult:
	if not on and def.power_output_mw > 0.0 and _running_plants(state) <= 1:
		return CommandResult.ok()
	var delta: float = def.power_draw_mw - def.power_output_mw
	var spare: float = PowerRules.supply_mw(state) - PowerRules.allocated_mw(state)
	if not on and def.power_output_mw > 0.0:
		spare += PowerRules.charge_mw(state)
	var needed: float = delta if on else -delta
	if needed > spare:
		return CommandResult.fail(&"no_spare_power", "needs %s MW; %s MW spare" % [needed, spare])
	return CommandResult.ok()


## A bank going on must fit its rate in the spare supply; going off always fits.
func _bank_check(state: GameState, room: RoomState, def: RoomDef) -> CommandResult:
	if not on or PowerRules.is_bank_on(state, room):
		return CommandResult.ok()
	var needed: int = PowerRules.max_charge_mw(state, def)
	var spare: float = PowerRules.supply_mw(state) - PowerRules.allocated_mw(state)
	if needed > spare:
		return CommandResult.fail(&"no_spare_power", "needs %d MW; %s MW spare" % [needed, spare])
	return CommandResult.ok()


## Sets the room's switch (a bank's charge rate).
func apply(state: GameState) -> void:
	var def: RoomDef = state.room_defs[state.base.find_room(room_id).def_id]
	if PowerRules.is_bank(def):
		state.power.charge_rates[room_id] = PowerRules.max_charge_mw(state, def) if on else 0
		state.events.post(&"power_allocation_changed", [])
		return
	var is_plant: bool = state.room_defs[state.base.find_room(room_id).def_id].power_output_mw > 0.0
	state.base.find_room(room_id).powered_on = on
	if on and is_plant:
		state.flags.erase(PlantHold.FLAG)
	if not on and is_plant:
		if _running_plants(state) == 0:
			state.flags[PlantHold.FLAG] = true
		PowerSystem.settle(state, room_id)
	state.events.post(&"power_allocation_changed", [])


## Returns JSON-safe data: type, room_id and on.
func to_dict() -> Dictionary:
	return {"type": String(TYPE), "room_id": String(room_id), "on": on}


## Number of running plants in [param state]'s base.
static func _running_plants(state: GameState) -> int:
	var count: int = 0
	for room: RoomState in state.base.rooms:
		var def: RoomDef = state.room_defs.get(room.def_id)
		if PowerRules.is_running(room, def) and def.power_output_mw > 0.0:
			count += 1
	return count
