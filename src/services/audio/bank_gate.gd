class_name SoundBankGate
extends RefCounted
## Sounds of the gate group (docs/content/m17-sound.md section 4), on the Gate bus, which is
## low-passed while the Gate station is not shown (the Drone in flight is on Effects: its feed
## turns the Gate bus down). Files: tools/audio/gen_gate.py.


## id to entry for this group, merged by [method SoundBank.merged].
static func entries() -> Dictionary[StringName, SoundEntry]:
	return {
		&"gate_seal": _shot("gate_seal", 3, {&"volume_db": -2.0, &"pitch_jitter": 0.02}),
		&"gate_seal_final": _shot("gate_seal_final", 2, {&"max_voices": 2}),
		&"gate_incoming_seal":
		_shot("gate_incoming_seal", 3, {&"volume_db": -4.0, &"pitch_jitter": 0.02}),
		&"gate_dial_hum":
		SoundEntry.make(
			SoundBank.takes("gate", "gate_dial_hum", 1),
			AudioBuses.GATE,
			{&"loop": true, &"stops_on_pause": true, &"volume_db": -8.0}
		),
		&"gate_open": _shot("gate_open", 2, {&"max_voices": 2}),
		&"gate_horizon":
		SoundEntry.make(
			SoundBank.takes("gate", "gate_horizon", 1),
			AudioBuses.GATE,
			{&"loop": true, &"volume_db": -6.0}
		),
		&"gate_close": _shot("gate_close", 2, {&"max_voices": 2}),
		&"gate_dial_fail": _shot("gate_dial_fail", 2, {&"max_voices": 2}),
		&"gate_fail_no_answer": _shot("gate_fail_no_answer", 1, {&"max_voices": 1}),
		&"gate_fail_no_charge": _shot("gate_fail_no_charge", 1, {&"max_voices": 1}),
		&"gate_fail_overload": _shot("gate_fail_overload", 1, {&"max_voices": 1}),
		&"gate_fail_blocked": _shot("gate_fail_blocked", 1, {&"max_voices": 1}),
		&"gate_shutter_close": _shot("gate_shutter_close", 1, {&"max_voices": 2}),
		&"gate_shutter_open": _shot("gate_shutter_open", 1, {&"max_voices": 2}),
		&"gate_step_through": _shot("gate_step_through", 2, {&"pitch_jitter": 0.04}),
		&"gate_drone_flight":
		SoundEntry.make(
			SoundBank.takes("gate", "gate_drone_flight", 1),
			AudioBuses.EFFECTS,
			{&"loop": true, &"max_voices": 1, &"volume_db": -12.0}
		),
		&"gate_drone_launch": _shot("gate_drone_launch", 1, {&"max_voices": 2}),
	}


static func _shot(id: String, take_count: int, options: Dictionary = {}) -> SoundEntry:
	return SoundEntry.make(SoundBank.takes("gate", id, take_count), AudioBuses.GATE, options)
