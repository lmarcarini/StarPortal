class_name AudioBuses
extends RefCounted
## Bus names of default_bus_layout.tres and the pure rules that map settings to bus state.
## Layout: Master; Music, Effects, Voice, Ambience send to Master; UI and World send to
## Effects; Gate sends to World; Radio sends to Voice.
## Design: docs/content/m17-sound.md section 2.

const MASTER: StringName = &"Master"
const MUSIC: StringName = &"Music"
const EFFECTS: StringName = &"Effects"
const UI: StringName = &"UI"
const WORLD: StringName = &"World"
const GATE: StringName = &"Gate"
const VOICE: StringName = &"Voice"
const RADIO: StringName = &"Radio"
const AMBIENCE: StringName = &"Ambience"

## Setting key of the audio section to the bus it controls.
const VOLUME_BUSES: Dictionary[StringName, StringName] = {
	&"master": MASTER,
	&"music": MUSIC,
	&"effects": EFFECTS,
	&"voice": VOICE,
	&"ambience": AMBIENCE,
}
## Buses muffled while the pause menu is open.
const MUFFLED: Array[StringName] = [WORLD, GATE, VOICE, AMBIENCE]
## Buses that go on while the pause menu freezes the game; every other sound stops where it is.
const HEARD_IN_MENU: Array[StringName] = [UI, MUSIC]
## Index of the menu-muffle low-pass in each of [constant MUFFLED] (800 Hz).
const MUFFLE_EFFECT: int = 0
## Index of the Gate bus's second effect: the low-pass used while the Gate station is not shown.
const GATE_OFFSCREEN_EFFECT: int = 1
## Level change of a muffled bus, in dB.
const MUFFLE_DB: float = -6.0
## dB used for a linear volume of 0 (the bus is also muted).
const SILENT_DB: float = -80.0


## How a player on [param bus_name] takes the pause menu: it plays on, or stops and resumes.
static func player_mode(bus_name: StringName) -> Node.ProcessMode:
	if HEARD_IN_MENU.has(bus_name):
		return Node.PROCESS_MODE_ALWAYS
	return Node.PROCESS_MODE_PAUSABLE


## Linear volume 0..1 as dB; 0 is [constant SILENT_DB].
static func linear_to_bus_db(linear: float) -> float:
	if linear <= 0.0:
		return SILENT_DB
	return maxf(linear_to_db(linear), SILENT_DB)


## True if bus [param bus_name] exists in the loaded layout.
static func exists(bus_name: StringName) -> bool:
	return AudioServer.get_bus_index(bus_name) >= 0


## Sets a bus's volume from [param linear] plus [param extra_db]; 0 mutes it.
static func set_volume(bus_name: StringName, linear: float, extra_db: float = 0.0) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_bus_db(linear) + extra_db)
	AudioServer.set_bus_mute(index, linear <= 0.0)


## Mutes or unmutes [param bus_name] without touching its volume.
static func set_muted(bus_name: StringName, muted: bool) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index >= 0:
		AudioServer.set_bus_mute(index, muted)


## Turns effect [param effect] of [param bus_name] on or off (no-op if it does not exist).
static func set_effect(bus_name: StringName, effect: int, enabled: bool) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index >= 0 and effect < AudioServer.get_bus_effect_count(index):
		AudioServer.set_bus_effect_enabled(index, effect, enabled)


## Current volume of [param bus_name] in dB (0.0 if it does not exist).
static func get_db(bus_name: StringName) -> float:
	var index: int = AudioServer.get_bus_index(bus_name)
	return AudioServer.get_bus_volume_db(index) if index >= 0 else 0.0


## True if [param bus_name] is muted.
static func is_muted(bus_name: StringName) -> bool:
	var index: int = AudioServer.get_bus_index(bus_name)
	return index >= 0 and AudioServer.is_bus_mute(index)


## True if effect [param effect] of [param bus_name] exists and is on.
static func is_effect_on(bus_name: StringName, effect: int) -> bool:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0 or effect >= AudioServer.get_bus_effect_count(index):
		return false
	return AudioServer.is_bus_effect_enabled(index, effect)
