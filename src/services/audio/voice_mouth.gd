class_name VoiceMouth
extends RefCounted
## What a mouth does to say one voice phrase: read off the sound itself, [constant RATE] times a
## second, as how open it is (the loudness) and how wide or round (how bright the sound is: an "ee"
## or an "s" is wide, an "oo" round). Each phrase is read once, on another thread, and kept; until
## that is done the mouth stays shut.
## Bible: docs/content/m17-sound.md ("Mouths")

## Readings a second.
const RATE: int = 60
## Only every so many samples is read.
const SKIP: int = 3
## Frames decoded at a time, and the longest phrase read, in seconds.
const CHUNK: int = 4096
const LONGEST: float = 20.0
## The share of the loudest reading under which the mouth is shut, and at which it is wide open.
const QUIET: float = 0.10
const LOUD: float = 0.85
## Phrases kept.
const LIMIT: int = 64

static var _kept: Dictionary[AudioStream, VoiceMouth] = {}

var _readings: PackedVector2Array = []
var _task: int = -1


## The mouth of the phrase [param stream].
static func of(stream: AudioStream) -> VoiceMouth:
	if _kept.has(stream):
		return _kept[stream]
	while _kept.size() >= LIMIT:
		var oldest: AudioStream = _kept.keys()[0]
		_kept[oldest].finish()
		_kept.erase(oldest)
	var mouth := VoiceMouth.new()
	_kept[stream] = mouth
	mouth._task = WorkerThreadPool.add_task(mouth._read.bind(stream), false, "Voice")
	return mouth


## Open (0 to 1) and wide (1) or round (-1), [param seconds] into the phrase.
func at(seconds: float) -> Vector2:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return Vector2.ZERO
		finish()
	var place: float = seconds * RATE
	if place < 0.0 or place >= _readings.size() - 1:
		return Vector2.ZERO
	var before: int = int(place)
	return _readings[before].lerp(_readings[before + 1], place - before)


## Waits until the phrase is read.
func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## The readings of [param sound], played at [param per_second] samples a second.
static func read(sound: PackedFloat32Array, per_second: float) -> PackedVector2Array:
	var step: int = maxi(1, int(per_second / RATE))
	var loud := PackedFloat32Array()
	var bright := PackedFloat32Array()
	for start: int in range(0, sound.size() - step + 1, step):
		var power: float = 0.0
		var turns: int = 0
		for i: int in range(start + 1, start + step):
			power += sound[i] * sound[i]
			if (sound[i] < 0.0) != (sound[i - 1] < 0.0):
				turns += 1
		loud.append(sqrt(power / step))
		bright.append(float(turns) / step * per_second)
	return _shaped(_smooth(loud), _smooth(bright))


static func _shaped(loud: PackedFloat32Array, bright: PackedFloat32Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var most: float = 0.0
	for value: float in loud:
		most = maxf(most, value)
	if most <= 0.0005:
		out.resize(loud.size())
		return out
	# How bright the voice usually is, while it is heard.
	var heard: Array[float] = []
	for i: int in loud.size():
		if loud[i] > most * QUIET:
			heard.append(bright[i])
	heard.sort()
	var usual: float = heard[heard.size() / 2]
	for i: int in loud.size():
		var open: float = clampf(inverse_lerp(QUIET, LOUD, loud[i] / most), 0.0, 1.0)
		var wide: float = log(maxf(bright[i], 1.0) / maxf(usual, 1.0)) * 1.6
		out.append(Vector2(pow(open, 0.75), clampf(wide, -1.0, 1.0)))
	return out


static func _smooth(values: PackedFloat32Array) -> PackedFloat32Array:
	var out: PackedFloat32Array = values.duplicate()
	for i: int in range(1, values.size() - 1):
		out[i] = (values[i - 1] + values[i] * 2.0 + values[i + 1]) * 0.25
	return out


func _read(stream: AudioStream) -> void:
	var playback: AudioStreamPlayback = stream.instantiate_playback()
	if playback == null:
		return
	var rate: float = AudioServer.get_mix_rate()
	var left: int = int(minf(stream.get_length(), LONGEST) * rate)
	var sound := PackedFloat32Array()
	playback.start()
	while left > 0 and playback.is_playing():
		var frames: PackedVector2Array = playback.mix_audio(1.0, mini(left, CHUNK))
		if frames.is_empty():
			break
		for i: int in range(0, frames.size(), SKIP):
			sound.append(frames[i].x + frames[i].y)
		left -= frames.size()
	playback.stop()
	_readings = read(sound, rate / SKIP)
