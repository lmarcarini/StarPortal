class_name AudioLoops
extends Node
## Looping sounds by key, with fades. Owned by [AudioService], which advances it every frame.
## A loop's level is its volume (linear, set by the driver) times its fade (0..1) times the
## entry's volume_db; the fade moves on start, stop and while the sim is paused (for
## [member SoundEntry.stops_on_pause] loops).

## Seconds a fade in takes (start, and resume after a sim pause).
const FADE_IN_S: float = 0.4
## Seconds a stops_on_pause loop takes to fade out when the sim pauses.
const PAUSE_FADE_S: float = 0.5

## key to {player, entry, id, volume, fade, target, rate, stopping}, as [AudioLoops.Loop].
var _loops: Dictionary[StringName, Loop] = {}
var _sim_paused: bool = false


## One running loop.
class Loop:
	extends RefCounted
	var id: StringName = &""
	var entry: SoundEntry = null
	var player: AudioStreamPlayer = null
	var volume: float = 1.0
	var fade: float = 0.0
	var target: float = 1.0
	var rate: float = 1.0 / FADE_IN_S
	var stopping: bool = false


## Starts [param id] under [param key] fading in. The same id on the same key keeps running
## (returns true); another id on the key replaces the old loop at once. Returns false if the
## loop could not start.
func start(key: StringName, id: StringName, entry: SoundEntry, stream: AudioStream) -> bool:
	var old: Loop = _loops.get(key)
	if old != null and old.id == id and not old.stopping:
		return true
	if old != null:
		_free(key)
	var loop := Loop.new()
	loop.id = id
	loop.entry = entry
	loop.player = AudioStreamPlayer.new()
	loop.player.stream = _looping(stream)
	loop.player.bus = entry.bus
	loop.player.process_mode = AudioBuses.player_mode(entry.bus)
	add_child(loop.player)
	loop.target = 0.0 if (entry.stops_on_pause and _sim_paused) else 1.0
	_apply(loop)
	loop.player.play()
	loop.player.stream_paused = loop.target == 0.0
	_loops[key] = loop
	return true


## Fades loop [param key] out over [param fade_s] seconds, then frees it. No-op if absent.
func stop(key: StringName, fade_s: float) -> void:
	var loop: Loop = _loops.get(key)
	if loop == null:
		return
	if fade_s <= 0.0:
		_free(key)
		return
	loop.stopping = true
	loop.target = 0.0
	loop.rate = maxf(loop.fade, 0.01) / fade_s
	loop.player.stream_paused = false


## Stops every loop over [param fade_s].
func stop_all(fade_s: float) -> void:
	for key: StringName in _loops.keys():
		stop(key, fade_s)


## Sets the linear volume 0..1 of loop [param key] (1 is the entry's own level).
func set_volume(key: StringName, linear: float) -> void:
	var loop: Loop = _loops.get(key)
	if loop != null:
		loop.volume = clampf(linear, 0.0, 1.0)
		_apply(loop)


## Sets the pitch scale of loop [param key].
func set_pitch(key: StringName, scale: float) -> void:
	var loop: Loop = _loops.get(key)
	if loop != null:
		loop.player.pitch_scale = clampf(scale, 0.05, 8.0)


## True while loop [param key] exists (also while fading out to stop).
func is_running(key: StringName) -> bool:
	return _loops.has(key)


## The id playing under [param key], or &"".
func id_of(key: StringName) -> StringName:
	var loop: Loop = _loops.get(key)
	return loop.id if loop != null else &""


## The loop's current fade 0..1 (0 when absent); for tests.
func fade_of(key: StringName) -> float:
	var loop: Loop = _loops.get(key)
	return loop.fade if loop != null else 0.0


## The loop's player (null when absent); for tests.
func player_of(key: StringName) -> AudioStreamPlayer:
	var loop: Loop = _loops.get(key)
	return loop.player if loop != null else null


## Number of running loops.
func count() -> int:
	return _loops.size()


## Tells the loops whether the simulation is paused: stops_on_pause loops fade out or in.
func set_sim_paused(paused: bool) -> void:
	if paused == _sim_paused:
		return
	_sim_paused = paused
	for loop: Loop in _loops.values():
		if loop.entry.stops_on_pause and not loop.stopping:
			loop.target = 0.0 if paused else 1.0
			loop.rate = 1.0 / (PAUSE_FADE_S if paused else FADE_IN_S)
			loop.player.stream_paused = false


## Moves every fade by [param delta] seconds; frees loops that finished stopping.
func advance(delta: float) -> void:
	for key: StringName in _loops.keys():
		var loop: Loop = _loops[key]
		loop.fade = move_toward(loop.fade, loop.target, loop.rate * delta)
		_apply(loop)
		if loop.fade <= 0.0 and loop.target <= 0.0:
			if loop.stopping:
				_free(key)
			else:
				loop.player.stream_paused = true


func _apply(loop: Loop) -> void:
	var level: float = loop.volume * loop.fade
	loop.player.volume_db = AudioBuses.linear_to_bus_db(level) + loop.entry.volume_db


func _free(key: StringName) -> void:
	var loop: Loop = _loops[key]
	_loops.erase(key)
	loop.player.stop()
	loop.player.queue_free()


static func _looping(stream: AudioStream) -> AudioStream:
	var copy: AudioStream = stream.duplicate()
	if copy is AudioStreamOggVorbis:
		(copy as AudioStreamOggVorbis).loop = true
	elif copy is AudioStreamWAV:
		(copy as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	return copy
