class_name SoundBankGate
extends RefCounted
## Sounds of the gate group (see docs/content/m17-sound.md). Owned by that group's card: add
## entries here, nothing else needs to change. Example:
## [code]&"ui_click": SoundEntry.make(SoundBank.takes("gate", "ui_click", 3), &"UI",
## {&"pitch_jitter": 0.04}),[/code]


## id to entry for this group, merged by [method SoundBank.merged].
static func entries() -> Dictionary[StringName, SoundEntry]:
	return {}
