class_name SoundBankBase
extends RefCounted
## Sounds of the base group: plants, room power and construction, all on the World bus (see
## docs/content/m17-sound.md section 4). Files come from tools/audio/gen_base.py.


## id to entry for this group, merged by [method SoundBank.merged].
static func entries() -> Dictionary[StringName, SoundEntry]:
	var world: StringName = &"World"
	return {
		&"power_plant_start":
		SoundEntry.make(_t("power_plant_start", 2), world, {&"max_voices": 2, &"cooldown_s": 0.5}),
		&"power_plant_stop":
		SoundEntry.make(_t("power_plant_stop", 2), world, {&"max_voices": 2, &"cooldown_s": 0.5}),
		&"power_plant_hum":
		SoundEntry.make(_t("power_plant_hum", 1), world, {&"volume_db": -6.0, &"loop": true}),
		&"power_room_on":
		SoundEntry.make(
			_t("power_room_on", 3), world, {&"pitch_jitter": 0.03, &"cooldown_s": 0.15}
		),
		&"power_room_off":
		SoundEntry.make(
			_t("power_room_off", 3), world, {&"pitch_jitter": 0.03, &"cooldown_s": 0.15}
		),
		&"power_blackout":
		SoundEntry.make(_t("power_blackout", 1), world, {&"max_voices": 1, &"cooldown_s": 1.0}),
		&"power_brownout":
		SoundEntry.make(_t("power_brownout", 1), world, {&"max_voices": 1, &"cooldown_s": 1.0}),
		&"power_capacitors": SoundEntry.make(_t("power_capacitors", 1), world, {&"max_voices": 1}),
		&"build_start":
		SoundEntry.make(_t("build_start", 2), world, {&"max_voices": 2, &"cooldown_s": 0.3}),
		&"build_loop":
		SoundEntry.make(
			_t("build_loop", 1), world, {&"volume_db": -8.0, &"loop": true, &"stops_on_pause": true}
		),
		&"build_done": SoundEntry.make(_t("build_done", 1), world, {&"cooldown_s": 0.3}),
		&"build_dig_done": SoundEntry.make(_t("build_dig_done", 1), world, {&"max_voices": 1}),
		&"build_demolish":
		SoundEntry.make(_t("build_demolish", 1), world, {&"max_voices": 2, &"cooldown_s": 0.3}),
		&"build_door":
		SoundEntry.make(
			_t("build_door", 3),
			world,
			{&"pitch_jitter": 0.04, &"cooldown_s": 0.4, &"max_voices": 2}
		),
		&"base_damage":
		SoundEntry.make(_t("base_damage", 3), world, {&"pitch_jitter": 0.04, &"cooldown_s": 0.25}),
		&"base_repair": SoundEntry.make(_t("base_repair", 2), world, {&"cooldown_s": 0.25}),
	}


static func _t(id: String, count: int) -> Array[String]:
	return SoundBank.takes("base", id, count)
