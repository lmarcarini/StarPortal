class_name BaseSoundSnapshot
extends RefCounted
## What the base sounds can hear of the state at one moment, and the difference between two
## moments (pure; the driver keeps the last one). Read only.
## Design: docs/content/m17-sound.md section 4 (Base and power).

## Plants with a switch that stand undamaged: room id to running.
var plants: Dictionary[StringName, bool] = {}
## Other switchable rooms that stand undamaged: room id to running.
var rooms: Dictionary[StringName, bool] = {}
## Plants running, switchable or not.
var plants_running: int = 0
## Construction sites being built plus a level being dug.
var work: int = 0


## The snapshot of [param state]'s base.
static func take(state: GameState) -> BaseSoundSnapshot:
	var snap := BaseSoundSnapshot.new()
	var sites: Dictionary[StringName, bool] = {}
	for room: RoomState in state.base.rooms:
		var def: RoomDef = state.room_defs.get(room.def_id)
		if room.build_ticks_left > 0 and not room.is_demolishing():
			sites[room.site_key()] = true
		if def == null or not PowerRules.is_standing(room):
			continue
		var running: bool = PowerRules.is_running(room, def)
		var is_plant: bool = def.power_output_mw > 0.0
		if is_plant and running:
			snap.plants_running += 1
		if room.damaged or not PowerRules.has_switch(def):
			continue
		if is_plant:
			snap.plants[room.id] = running
		else:
			snap.rooms[room.id] = running
	snap.work = sites.size() + (1 if state.base.digging_level() > 0 else 0)
	return snap


## The sound ids to play for the step from [param before] to [param after], without repeats:
## power_blackout when the last plant stopped (nothing else then), else plant start and stop,
## and room on and off, once each however many rooms flipped. Rooms and plants that just
## appeared or went away (built, demolished, damaged) are not flips.
static func changes(before: BaseSoundSnapshot, after: BaseSoundSnapshot) -> Array[StringName]:
	var ids: Array[StringName] = []
	if before.plants_running > 0 and after.plants_running == 0:
		ids.append(&"power_blackout")
		return ids
	var plant_flips: Vector2i = _flips(before.plants, after.plants)
	var room_flips: Vector2i = _flips(before.rooms, after.rooms)
	_add(ids, &"power_plant_start", plant_flips.x)
	_add(ids, &"power_plant_stop", plant_flips.y)
	_add(ids, &"power_room_on", room_flips.x)
	_add(ids, &"power_room_off", room_flips.y)
	return ids


## Loop volume (linear 0..1) of the plant hum for [param running] plants: louder with more.
static func hum_volume(running: int) -> float:
	return clampf(0.35 + 0.25 * running, 0.0, 1.0)


## (turned on, turned off) among the ids present in both dictionaries.
static func _flips(
	before: Dictionary[StringName, bool], after: Dictionary[StringName, bool]
) -> Vector2i:
	var flips := Vector2i.ZERO
	for id: StringName in after:
		if not before.has(id) or before[id] == after[id]:
			continue
		if after[id]:
			flips.x += 1
		else:
			flips.y += 1
	return flips


static func _add(ids: Array[StringName], id: StringName, count: int) -> void:
	if count > 0:
		ids.append(id)
