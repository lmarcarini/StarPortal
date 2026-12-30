class_name AlertsAudioDriver
extends AudioDriver
## Driver of the alerts sounds (docs/content/m17-sound.md section 4): the incoming-wormhole
## klaxon and the incursion siren (loops), one-shot alerts, the tone of each pause or notice
## reason and the time bar clicks. Reads the EventBus only; the Gate card owns the incoming
## seal clunks.
##
## One-shots are queued as they arrive and played once each in the next frame, so ten notices
## in one tick are one [code]alert_notice[/code]. A player pause plays [code]time_pause[/code];
## an auto-pause (a pause_requested in the same frame) plays only its reason tone.

## Loop key of the klaxon.
const KLAXON_KEY: StringName = &"alert_klaxon"
## Loop key of the incursion siren.
const INCURSION_KEY: StringName = &"alert_incursion"

## Notices whose event has a sound of its own (alert_good, power_capacitors, the klaxon): one
## event is one sound (owner, 2026-12-23).
const HEARD_ALREADY: Array[StringName] = [
	&"research_done", &"capacitors_installed", &"incoming_wormhole"
]
## Signals of the EventBus to the handler that queues their alert.
const _ALERT_SIGNALS: Dictionary[StringName, StringName] = {
	&"team_distress": &"_on_distress",
	&"team_overdue": &"_on_distress",
	&"team_in_trouble": &"_on_distress",
	&"check_in_missed": &"_on_distress",
	&"research_done": &"_on_good",
	&"team_rescued": &"_on_good",
	&"committee_warning": &"_on_bad",
	&"member_deceased": &"_on_bad",
	&"team_lost": &"_on_bad",
	&"request_offered": &"_on_notice",
	&"staff_arrived": &"_on_notice",
	&"artefact_arrived": &"_on_notice",
	&"specimen_arrived": &"_on_notice",
	&"game_failed": &"_on_failed",
	&"incursion_warning": &"_on_incursion_warning",
}

var _queued: Array[StringName] = []
var _pending_pause: bool = false
var _auto_pause: bool = false
var _mode: ClockState.Mode = ClockState.Mode.RUNNING


## Ids that [code]pause_requested[/code] reasons map to: the tone id of each reason.
static func pause_tone(reason: StringName) -> StringName:
	return StringName("alert_pause_%s" % reason)


func _on_bind() -> void:
	_mode = state().clock.mode
	_queued.clear()
	_pending_pause = false
	_auto_pause = false
	for signal_name: StringName in _ALERT_SIGNALS:
		var event: Signal = EventBus.get(signal_name)
		listen(event, Callable(self, _ALERT_SIGNALS[signal_name]))
	listen(EventBus.incoming_wormhole, _on_incoming)
	listen(EventBus.incoming_answered, _on_incoming_over)
	listen(EventBus.incoming_ignored, _on_incoming_over)
	listen(EventBus.incoming_ended, _on_incoming_ended)
	listen(EventBus.wormhole_closed, _on_wormhole_closed)
	listen(EventBus.incursion_breached, _on_breached)
	listen(EventBus.incursion_ended, _on_incursion_ended)
	listen(EventBus.pause_requested, _on_pause_requested)
	listen(EventBus.notice_posted, _on_notice_posted)
	listen(EventBus.time_mode_changed, _on_time_mode_changed)
	listen(EventBus.speed_changed, _on_speed_changed)
	_start_loops_in_progress()


func _on_unbind() -> void:
	_queued.clear()
	_pending_pause = false
	_auto_pause = false
	service.stop_loop(KLAXON_KEY, 0.3)
	service.stop_loop(INCURSION_KEY, 0.3)


func _update(_delta: float) -> void:
	if just_bound:
		_queued.clear()
		return
	if _pending_pause and not _auto_pause:
		_queue(&"time_pause")
	_pending_pause = false
	_auto_pause = false
	var ids: Array[StringName] = _queued.duplicate()
	_queued.clear()
	for id: StringName in ids:
		service.play(id)


## A loaded game with an incoming wormhole or a breach under way starts its loop at once.
func _start_loops_in_progress() -> void:
	if state().gate.has_incoming():
		service.start_loop(&"alert_klaxon", KLAXON_KEY)
	if state().incursion.phase == IncursionState.Phase.BREACH:
		service.start_loop(&"alert_incursion", INCURSION_KEY)


## Queues [param id] once for the next frame.
func _queue(id: StringName) -> void:
	if not _queued.has(id):
		_queued.append(id)


func _on_distress(_a: Variant = null, _b: Variant = null) -> void:
	_queue(&"alert_distress")


func _on_good(_a: Variant = null, _b: Variant = null) -> void:
	_queue(&"alert_good")


func _on_bad(_a: Variant = null, _b: Variant = null) -> void:
	_queue(&"alert_bad")


func _on_notice(_a: Variant = null, _b: Variant = null) -> void:
	_queue(&"alert_notice")


func _on_failed(_a: Variant = null, _b: Variant = null) -> void:
	_queue(&"alert_failed")


func _on_incursion_warning(_a: Variant = null) -> void:
	_queue(&"alert_incursion_warning")


func _on_incoming(_faction: StringName) -> void:
	service.start_loop(&"alert_klaxon", KLAXON_KEY)


func _on_incoming_over(_faction: StringName) -> void:
	service.stop_loop(KLAXON_KEY, 0.3)


func _on_incoming_ended(_opened: bool, _caller: StringName, _world: StringName) -> void:
	service.stop_loop(KLAXON_KEY, 0.3)


func _on_wormhole_closed(_reason: StringName) -> void:
	service.stop_loop(KLAXON_KEY, 0.3)


func _on_breached() -> void:
	service.start_loop(&"alert_incursion", INCURSION_KEY)


func _on_incursion_ended(_report: Dictionary) -> void:
	service.stop_loop(INCURSION_KEY, 1.0)


## An auto-pause: its own tone, and no time_pause click for the pause it causes.
func _on_pause_requested(reason: StringName) -> void:
	_auto_pause = true
	_queue(_tone_of(reason))


## The tone of a pause or notice [param reason], or the generic one when it has none.
func _tone_of(reason: StringName) -> StringName:
	if service.bank.has(pause_tone(reason)):
		return pause_tone(reason)
	return SoundBankAlerts.PAUSE_FALLBACK


## A notice (the game does not pause for it): its reason's tone, unless the event itself
## already sounds.
func _on_notice_posted(reason: StringName) -> void:
	if HEARD_ALREADY.has(reason):
		return
	_queue(_tone_of(reason))


## Player pause and resume (RUNNING <-> PAUSED); holds and hold releases make no click.
func _on_time_mode_changed(mode: int) -> void:
	var before: ClockState.Mode = _mode
	_mode = mode as ClockState.Mode
	if before == ClockState.Mode.RUNNING and _mode == ClockState.Mode.PAUSED:
		_pending_pause = true
	elif before == ClockState.Mode.PAUSED and _mode == ClockState.Mode.RUNNING:
		_queue(&"time_resume")


func _on_speed_changed(_speed_index: int) -> void:
	_queue(&"time_speed")
