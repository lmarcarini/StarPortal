class_name BaseAudioDriver
extends AudioDriver
## Driver of the base sounds: plants, room power and construction. Diffs a
## [BaseSoundSnapshot] on the power and construction events and once per frame, and listens to
## the one-shot events. The first snapshot after a bind is silent except for the loops.
## Design: docs/content/m17-sound.md section 4 (Base and power).

const HUM_KEY: StringName = &"base_plant_hum"
const BUILD_KEY: StringName = &"base_build_loop"
const HUM_FADE_S: float = 1.5
const BUILD_FADE_S: float = 1.0

var _last: BaseSoundSnapshot = null


func _on_bind() -> void:
	_last = null
	listen(EventBus.power_allocation_changed, _refresh)
	listen(EventBus.room_build_started, _on_build_started)
	listen(EventBus.room_built, _on_one_shot.bind(&"build_done"))
	listen(EventBus.level_dug, _on_level_dug)
	listen(EventBus.room_demolished, _on_one_shot.bind(&"build_demolish"))
	listen(EventBus.supply_dropped, _on_supply_dropped)
	listen(EventBus.room_finished_off, _on_finished_off)
	listen(EventBus.capacitors_installed, _on_one_shot.bind(&"power_capacitors"))
	listen(EventBus.door_changed, _on_door_changed)
	listen(EventBus.room_doors_changed, _on_doors_changed)
	listen(EventBus.room_damaged, _on_one_shot.bind(&"base_damage"))
	listen(EventBus.room_repaired, _on_one_shot.bind(&"base_repair"))


func _on_unbind() -> void:
	_last = null


func _update(_delta: float) -> void:
	_refresh()


## Takes a snapshot, plays what changed since the last one, and sets the loops.
func _refresh() -> void:
	var now: BaseSoundSnapshot = BaseSoundSnapshot.take(state())
	var before: BaseSoundSnapshot = _last
	_last = now
	if before != null:
		for id: StringName in BaseSoundSnapshot.changes(before, now):
			service.play(id)
	_set_loops(now, before)


func _set_loops(now: BaseSoundSnapshot, before: BaseSoundSnapshot) -> void:
	if now.plants_running > 0:
		if not service.is_loop_running(HUM_KEY):
			service.start_loop(&"power_plant_hum", HUM_KEY)
		if before == null or before.plants_running != now.plants_running:
			service.set_loop_volume(HUM_KEY, BaseSoundSnapshot.hum_volume(now.plants_running))
	elif before == null or before.plants_running > 0:
		service.stop_loop(HUM_KEY, HUM_FADE_S)
	if now.work > 0:
		if not service.is_loop_running(BUILD_KEY):
			service.start_loop(&"build_loop", BUILD_KEY)
	elif before == null or before.work > 0:
		service.stop_loop(BUILD_KEY, BUILD_FADE_S)


func _on_one_shot(_arg: Variant, id: StringName) -> void:
	_refresh()
	service.play(id)


func _on_build_started(_site: StringName) -> void:
	_refresh()
	service.play(&"build_start")


func _on_level_dug(_level: int) -> void:
	_refresh()
	service.play(&"build_dig_done")


func _on_supply_dropped(_room: StringName, _charge_mw: int, _rooms_off: int) -> void:
	_brownout()


func _on_finished_off(_room: StringName, _need_mw: int, _spare_mw: int) -> void:
	_brownout()


## The lights sag, unless the base is dark already (the blackout covers it).
func _brownout() -> void:
	if BaseSoundSnapshot.take(state()).plants_running > 0:
		service.play(&"power_brownout")


func _on_door_changed(_level: int, _cell: Vector2i) -> void:
	service.play(&"build_door")


func _on_doors_changed(_room: StringName) -> void:
	service.play(&"build_door")
