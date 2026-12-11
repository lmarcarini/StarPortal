class_name SoundBankAlerts
extends RefCounted
## Sounds of the alerts group (docs/content/m17-sound.md section 4): alarms, notices, one tone
## per pause reason and the time bar clicks. All on the Effects bus except the clicks (UI).

## Reasons the simulation posts today, as pause_requested(reason) (incoming_wormhole) or
## notice_posted(reason) (the others, which never pause); each has the entry
## alert_pause_<reason>. Keep in step with the INCOMING_PAUSE and NOTICE_REASON constants.
const PAUSE_REASONS: Array[StringName] = [
	&"document_received", &"research_done", &"capacitors_installed", &"incoming_wormhole"
]
## Tone of a reason that has no entry of its own.
const PAUSE_FALLBACK: StringName = &"alert_pause_generic"


## id to entry for this group, merged by [method SoundBank.merged].
static func entries() -> Dictionary[StringName, SoundEntry]:
	var all: Dictionary[StringName, SoundEntry] = {
		&"alert_klaxon": _one(&"alert_klaxon", -3.0, {&"loop": true}),
		&"alert_incursion": _one(&"alert_incursion", -3.0, {&"loop": true}),
		&"alert_incursion_warning": _one(&"alert_incursion_warning", -3.0, {&"max_voices": 1}),
		&"alert_distress": _one(&"alert_distress", -4.0, {&"cooldown_s": 1.0, &"max_voices": 1}),
		&"alert_good": _one(&"alert_good", -4.0, {&"cooldown_s": 0.5}),
		&"alert_bad": _one(&"alert_bad", -3.0, {&"cooldown_s": 0.5}),
		&"alert_notice": _one(&"alert_notice", -5.0, {&"cooldown_s": 0.5}),
		&"alert_failed": _one(&"alert_failed", -2.0, {&"max_voices": 1}),
		PAUSE_FALLBACK: _one(PAUSE_FALLBACK, -5.0, {&"cooldown_s": 0.3, &"max_voices": 1}),
		&"time_pause": _click(&"time_pause", -4.0),
		&"time_resume": _click(&"time_resume", -6.0),
		&"time_speed": _click(&"time_speed", -8.0),
	}
	for reason: StringName in PAUSE_REASONS:
		var id := StringName("alert_pause_%s" % reason)
		all[id] = _one(id, -5.0, {&"cooldown_s": 0.3, &"max_voices": 1})
	return all


## One-take Effects-bus entry of [param id] with [param options].
static func _one(id: StringName, volume_db: float, options: Dictionary) -> SoundEntry:
	options[&"volume_db"] = volume_db
	if not options.has(&"pitch_jitter") and not options.get(&"loop", false):
		options[&"pitch_jitter"] = 0.01
	return SoundEntry.make(SoundBank.takes("alerts", String(id), 1), &"Effects", options)


## Three-take, UI-bus time bar click of [param id].
static func _click(id: StringName, volume_db: float) -> SoundEntry:
	return SoundEntry.make(
		SoundBank.takes("alerts", String(id), 3),
		&"UI",
		{&"volume_db": volume_db, &"pitch_jitter": 0.03, &"cooldown_s": 0.05}
	)
