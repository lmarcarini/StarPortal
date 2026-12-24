class_name SoundBankMusic
extends RefCounted
## The music (see docs/content/m17-sound.md section 7): the main menu's theme, the music under
## play and the artefact screen's, all loops on the Music bus. Played by [MusicAudioDriver].
## Files come from tools/music/. The game's track (game_theme.tres) plays two versions of the
## same bars together, toned down and full; the driver sets which is heard. Each file opens once
## and then loops from its import setting [code]loop_offset[/code], where the ending is still
## ringing under the opening.

## Folder of the music files.
const DIR: String = "res://audio/music"


## id to entry for this group, merged by [method SoundBank.merged].
static func entries() -> Dictionary[StringName, SoundEntry]:
	return {
		&"music_menu": _track("menu_theme_1.ogg", 2.0),
		&"music_game": _track("game_theme.tres", -4.0),
		&"music_artefact": _track("artefact_theme_1.ogg", -1.0),
	}


static func _track(file: String, volume_db: float) -> SoundEntry:
	var paths: Array[String] = ["%s/%s" % [DIR, file]]
	var options: Dictionary = {&"loop": true, &"max_voices": 1, &"volume_db": volume_db}
	return SoundEntry.make(paths, AudioBuses.MUSIC, options)
