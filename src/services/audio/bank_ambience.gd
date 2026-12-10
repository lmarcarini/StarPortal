class_name SoundBankAmbience
extends RefCounted
## Sounds of the ambience group (see docs/content/m17-sound.md). Owned by that group's card: add
## entries here, nothing else needs to change. Example:
## [code]&"ui_click": SoundEntry.make(SoundBank.takes("ambience", "ui_click", 3), &"UI",
## {&"pitch_jitter": 0.04}),[/code]


## id to entry for this group, merged by [method SoundBank.merged].
static func entries() -> Dictionary[StringName, SoundEntry]:
	return {}
