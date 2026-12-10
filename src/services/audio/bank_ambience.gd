class_name SoundBankAmbience
extends RefCounted
## Sounds of the ambience group (see docs/content/m17-sound.md section 4): the background beds,
## all loops on the Ambience bus, quiet by design. Played by [AmbienceAudioDriver].
## Files come from tools/audio/gen_ambience.py.


## id to entry for this group, merged by [method SoundBank.merged].
static func entries() -> Dictionary[StringName, SoundEntry]:
	return {
		&"amb_gate_hall": _bed("amb_gate_hall", -9.0),
		&"amb_base": _bed("amb_base", -9.0),
		&"amb_base_deep": _bed("amb_base_deep", -9.0),
		&"amb_office": _bed("amb_office", -12.0),
	}


static func _bed(id: String, volume_db: float) -> SoundEntry:
	var options: Dictionary = {&"loop": true, &"max_voices": 1, &"volume_db": volume_db}
	return SoundEntry.make(SoundBank.takes("ambience", id, 1), AudioBuses.AMBIENCE, options)
