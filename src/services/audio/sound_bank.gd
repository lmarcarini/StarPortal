class_name SoundBank
extends RefCounted
## The sound bank: sound id to [SoundEntry]. The default bank ([method merged]) merges the
## seven group files, one per feature card, so cards never edit the same file:
## [SoundBankUi], [SoundBankGate], [SoundBankBase], [SoundBankComms], [SoundBankAlerts],
## [SoundBankAmbience], [SoundBankMusic] (each a static [code]entries()[/code] in
## bank_<group>.gd). A group file may name a sound before its Ogg files exist: the service skips
## missing files with one warning.
## Design: docs/content/m17-sound.md section 3.

## Resource folder of the generated sounds (tools/audio/ writes <group>/<id>_<n>.ogg here).
const SFX_DIR: String = "res://audio/sfx"

## id to entry.
var entries: Dictionary[StringName, SoundEntry] = {}


## Paths of takes 1..[param count] of [param id] in [param group]:
## [code]res://audio/sfx/<group>/<id>_<n>.ogg[/code].
static func takes(group: String, id: String, count: int = 1) -> Array[String]:
	var paths: Array[String] = []
	for take: int in range(1, count + 1):
		paths.append("%s/%s/%s_%d.ogg" % [SFX_DIR, group, id, take])
	return paths


## The bank of the game: every group file merged, plus [method test_entries].
## A duplicate id across groups asserts and keeps the first.
static func merged() -> SoundBank:
	var bank := SoundBank.new()
	bank.add_all(SoundBankUi.entries())
	bank.add_all(SoundBankGate.entries())
	bank.add_all(SoundBankBase.entries())
	bank.add_all(SoundBankComms.entries())
	bank.add_all(SoundBankAlerts.entries())
	bank.add_all(SoundBankAmbience.entries())
	bank.add_all(SoundBankMusic.entries())
	bank.add_all(test_entries())
	return bank


## Sounds used by the service's own tests (audio/sfx/test/).
static func test_entries() -> Dictionary[StringName, SoundEntry]:
	return {
		&"test_beep": SoundEntry.make(takes("test", "test_beep", 1), &"UI", {&"max_voices": 2}),
		&"test_loop": SoundEntry.make(takes("test", "test_beep", 1), &"Ambience", {&"loop": true}),
		&"test_loop_pausing":
		SoundEntry.make(
			takes("test", "test_beep", 1), &"World", {&"loop": true, &"stops_on_pause": true}
		),
	}


## True if [param id] is in the bank.
func has(id: StringName) -> bool:
	return entries.has(id)


## The entry of [param id], or null.
func get_entry(id: StringName) -> SoundEntry:
	return entries.get(id)


## Adds every entry of [param more]; an id already present asserts and is kept as it was.
func add_all(more: Dictionary[StringName, SoundEntry]) -> void:
	for id: StringName in more:
		assert(not entries.has(id), "SoundBank: duplicate sound id %s" % id)
		if not entries.has(id):
			entries[id] = more[id]
