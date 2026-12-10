class_name SoundEntry
extends RefCounted
## One sound of the bank: which files to play and how. Build it with [method make] from a
## bank file; see [SoundBank] for the bank files and [AudioService] for playing.
## Design: docs/content/m17-sound.md section 3.

const _KEYS: Array[StringName] = [
	&"volume_db", &"pitch_jitter", &"max_voices", &"cooldown_s", &"loop", &"stops_on_pause"
]

## Resource paths of the takes (variations). One is picked at random per play.
var takes: Array[String] = []
## Name of the audio bus the sound plays on (see [AudioBuses]).
var bus: StringName = &"Effects"
## Volume offset of this sound, in dB.
var volume_db: float = 0.0
## Random pitch change per play: the pitch scale is 1 +/- this (0.05 is about 5%).
var pitch_jitter: float = 0.0
## Most simultaneous plays of this id; a new play beyond it replaces the oldest.
var max_voices: int = 4
## Seconds after a play during which another play of the same id is ignored.
var cooldown_s: float = 0.0
## True for a loop, started with [method AudioService.start_loop] (not [method AudioService.play]).
var loop: bool = false
## For a loop: fade it out while the simulation is paused and back in on resume.
var stops_on_pause: bool = false


## Builds an entry. [param options] may hold any of: volume_db (float), pitch_jitter (float),
## max_voices (int), cooldown_s (float), loop (bool), stops_on_pause (bool). Unknown keys assert.
## Example: [code]SoundEntry.make(SoundBank.takes("ui", "ui_click", 3), &"UI",
## {&"pitch_jitter": 0.04, &"cooldown_s": 0.03})[/code]
static func make(
	take_paths: Array[String], bus_name: StringName, options: Dictionary = {}
) -> SoundEntry:
	var entry := SoundEntry.new()
	entry.takes = take_paths
	entry.bus = bus_name
	for key: StringName in options:
		assert(_KEYS.has(key), "SoundEntry: unknown option %s" % key)
		entry.set(key, options[key])
	return entry
