## Tests for the mouths of voice phrases: open where the sound is loud, shut in its pauses, wider
## the brighter it sounds, and read from a real phrase.
## Design: docs/content/m17-sound.md ("Mouths")
extends GdUnitTestSuite

const RATE: float = 12000.0


## A second of a tone of [param pitch] with [param loud] for its loudness.
func _tone(pitch: float, loud: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i: int in int(RATE):
		out.append(sin(i / RATE * TAU * pitch) * loud)
	return out


func test_the_mouth_opens_with_the_sound_and_shuts_in_a_pause() -> void:
	var sound: PackedFloat32Array = _tone(200.0, 0.5)
	sound.append_array(_tone(200.0, 0.0))
	var mouth: PackedVector2Array = VoiceMouth.read(sound, RATE)
	assert_float(mouth[VoiceMouth.RATE / 2].x).is_greater(0.9)
	assert_float(mouth[VoiceMouth.RATE * 3 / 2].x).is_equal(0.0)


func test_a_bright_sound_is_wide_and_a_dull_one_round() -> void:
	var sound: PackedFloat32Array = _tone(400.0, 0.5)
	sound.append_array(_tone(150.0, 0.5))
	sound.append_array(_tone(400.0, 0.5))
	sound.append_array(_tone(1600.0, 0.5))
	var mouth: PackedVector2Array = VoiceMouth.read(sound, RATE)
	assert_float(mouth[VoiceMouth.RATE * 3 / 2].y).is_less(-0.5)
	assert_float(mouth[VoiceMouth.RATE * 7 / 2].y).is_greater(0.5)


func test_silence_keeps_it_shut() -> void:
	for reading: Vector2 in VoiceMouth.read(_tone(200.0, 0.0), RATE):
		assert_object(reading).is_equal(Vector2.ZERO)


func test_a_real_phrase_moves_the_mouth_and_is_read_once() -> void:
	var phrase: AudioStream = load("res://audio/voice/human_male/1.ogg")
	var mouth: VoiceMouth = VoiceMouth.of(phrase)
	mouth.finish()
	var opens: int = 0
	var was_open: bool = false
	for i: int in int(phrase.get_length() * 50.0):
		var is_open: bool = mouth.at(i / 50.0).x > 0.3
		opens += 1 if is_open and not was_open else 0
		was_open = is_open
	assert_int(opens).is_greater(1)
	assert_object(mouth.at(phrase.get_length() + 1.0)).is_equal(Vector2.ZERO)
	assert_object(mouth.at(-0.1)).is_equal(Vector2.ZERO)
	assert_object(VoiceMouth.of(phrase)).is_same(mouth)
