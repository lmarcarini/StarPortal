class_name GateAudioDriver
extends AudioDriver
## Driver of the gate sounds (docs/content/m17-sound.md section 4). Each frame it reads the
## Ring's [RingLook] from the running simulation (as the Gate station does) and diffs it with
## the last one: seals rising, phase changes (hum, burst, horizon, close). A dial that resolves
## without a lock plays the sound of its reason (HorizonFailure) from
## [code]dial_resolved[/code]. The first look after a bind is only
## remembered (an open Ring starts its horizon loop, silently). Seals that
## light together are played one after the other, [constant SEAL_GAP_S] apart.

## Loop keys.
const HUM: StringName = &"gate_hum"
const HORIZON: StringName = &"gate_horizon"
## Seconds between clunks when several seals light in one frame (dial).
const SEAL_GAP_S: float = 0.16
## Seconds between clunks of an incoming wormhole's seals ("faster").
const INCOMING_GAP_S: float = 0.09
## Pitch of the first seal clunk and of the last, and of the hum at 0 and 7 seals.
const SEAL_PITCH_LOW: float = 0.9
const SEAL_PITCH_HIGH: float = 1.3
const HUM_PITCH_LOW: float = 0.7
const HUM_PITCH_HIGH: float = 1.6
## Pitch of the final seal's clunk as the blow of a caller on the closed Shutter.
const HIT_PITCH: float = 0.5
## Fade-out of the hum when the burst takes over, and of the horizon when the Ring closes.
const HUM_FADE_S: float = 0.4
const HORIZON_FADE_S: float = 0.6

var _last: RingLook = null
var _queued: Array[Array] = []
var _gap_left: float = 0.0
var _failed_dial: bool = false


func _on_bind() -> void:
	_last = null
	_queued.clear()
	_gap_left = 0.0
	_failed_dial = false
	listen(EventBus.dial_resolved, _on_dial_resolved)
	listen(EventBus.shutter_changed, _on_shutter_changed)
	listen(EventBus.incoming_ended, _on_incoming_ended)
	listen(EventBus.team_sent, _on_team_sent)
	listen(EventBus.team_returned, _on_team_returned)
	listen(EventBus.drone_launched, _on_drone_launched)


func _on_unbind() -> void:
	_last = null
	_queued.clear()


func _update(delta: float) -> void:
	_gap_left = maxf(_gap_left - delta, 0.0)
	var look: RingLook = _look_now()
	if _last == null:
		_remember_loaded(look)
	else:
		_diff(_last, look)
		_last = look
	_play_queued()


## The Ring's look now, as the Gate station computes it.
func _look_now() -> RingLook:
	return RingLook.of_state(state())


## First look after a bind: no sound for what is already true, but the loops that belong to it.
func _remember_loaded(look: RingLook) -> void:
	_last = look
	match look.phase:
		RingLook.Phase.DIALING:
			_start_hum(look.seals)
		RingLook.Phase.OPEN:
			service.start_loop(&"gate_horizon", HORIZON)


func _diff(before: RingLook, now: RingLook) -> void:
	if now.phase != before.phase:
		_phase_changed(before, now)
	elif now.phase == RingLook.Phase.DIALING and now.seals != before.seals:
		_dial_seals(before.seals, now.seals)
		service.set_loop_pitch(HUM, _hum_pitch(now.seals))


func _phase_changed(before: RingLook, now: RingLook) -> void:
	if before.phase == RingLook.Phase.DIALING:
		service.stop_loop(HUM, HUM_FADE_S)
	if before.phase == RingLook.Phase.OPEN:
		service.stop_loop(HORIZON, HORIZON_FADE_S)
		service.play(&"gate_close")
	match now.phase:
		RingLook.Phase.DIALING:
			_start_hum(now.seals)
			_dial_seals(0, now.seals)
		RingLook.Phase.OPEN:
			_opened(before)
		RingLook.Phase.INCOMING:
			for _seal: int in RingLook.SEALS:
				_queued.append([&"gate_incoming_seal", 1.0, INCOMING_GAP_S])
	if before.phase == RingLook.Phase.DIALING and now.phase == RingLook.Phase.IDLE:
		_dial_fell_through()
	_failed_dial = false


## The Ring opened: a dial that locked (its eighth seal, unless the lock sequence already played
## it, then the burst) or an answered call.
func _opened(before: RingLook) -> void:
	if before.phase == RingLook.Phase.DIALING and before.seals < RingLook.SEALS:
		_queued.append([&"gate_seal_final", 1.0, 0.0])
	_queued.append([&"gate_open", 1.0, 0.0])
	service.start_loop(&"gate_horizon", HORIZON)


## A dial ended without opening: the fail sound (once, when dial_resolved said so or not).
func _dial_fell_through() -> void:
	if not _failed_dial:
		service.play(&"gate_dial_fail")


func _dial_seals(from_seals: int, to_seals: int) -> void:
	for seal: int in range(from_seals + 1, mini(to_seals, RingLook.SEALS - 1) + 1):
		_queued.append([&"gate_seal", _seal_pitch(seal), SEAL_GAP_S])
	if to_seals >= RingLook.SEALS and from_seals < RingLook.SEALS:
		_queued.append([&"gate_seal_final", 1.0, 0.0])


func _start_hum(seals: int) -> void:
	service.start_loop(&"gate_dial_hum", HUM)
	service.set_loop_pitch(HUM, _hum_pitch(seals))


func _play_queued() -> void:
	while not _queued.is_empty() and _gap_left <= 0.0:
		var item: Array = _queued.pop_front()
		var id: StringName = item[0]
		var pitch: float = item[1]
		var gap: float = item[2]
		service.play(id, pitch)
		_gap_left = gap


## Pitch of the clunk of seal [param seal] (1 to 7): a little higher each time.
static func _seal_pitch(seal: int) -> float:
	return lerpf(SEAL_PITCH_LOW, SEAL_PITCH_HIGH, float(seal - 1) / float(RingLook.SEALS - 2))


## Pitch of the dial hum with [param seals] locked.
static func _hum_pitch(seals: int) -> float:
	return lerpf(HUM_PITCH_LOW, HUM_PITCH_HIGH, minf(1.0, float(seals) / float(RingLook.SEALS - 1)))


func _on_dial_resolved(outcome: int, _address_key: String) -> void:
	var reason: HorizonFailure.Kind = HorizonFailure.of_outcome(outcome as DialOutcome.Kind)
	if reason == HorizonFailure.Kind.NONE:
		return
	_failed_dial = true
	_queued.clear()
	# On the dialing screen the Ring is seen, and heard, once it has gone (DialFailureShow).
	if not state().clock.holds.has(GateDialFlow.HOLD):
		service.play(HorizonFailure.SOUNDS[reason])


func _on_shutter_changed(closed: bool) -> void:
	service.play(&"gate_shutter_close" if closed else &"gate_shutter_open")


## A caller shut out: a heavy blow on the closed Shutter.
func _on_incoming_ended(opened: bool, _caller: StringName, _world: StringName) -> void:
	if not opened:
		service.play(&"gate_seal_final", HIT_PITCH)


func _on_team_sent(_world_id: StringName, _purpose: int, _team: Array) -> void:
	service.play(&"gate_step_through")


func _on_team_returned(_world_id: StringName, _purpose: int, _success: bool, _team: Array) -> void:
	service.play(&"gate_step_through")


func _on_drone_launched(_world_id: StringName) -> void:
	service.play(&"gate_drone_launch")
