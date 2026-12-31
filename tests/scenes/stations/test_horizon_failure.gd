## Tests for HorizonFailure, the Ring's show of why a dial failed: each reason from the outcome or
## the refusal, each show starting and ending with an empty Ring, what sets the four apart, and the
## calm version with reduced motion.
## Bible: docs/content/interface-reference.md section 7
extends GdUnitTestSuite

const KINDS: Array[HorizonFailure.Kind] = [
	HorizonFailure.Kind.NO_ANSWER,
	HorizonFailure.Kind.NO_CHARGE,
	HorizonFailure.Kind.NO_CAPACITY,
	HorizonFailure.Kind.BLOCKED,
]

var _show: HorizonFailure = null


func before_test() -> void:
	Settings.set_value(&"display", &"ambient_movement", true)
	_show = HorizonFailure.new()


func after_test() -> void:
	Settings.set_value(&"display", &"ambient_movement", true)


func _at(kind: HorizonFailure.Kind, age: float) -> HorizonFailure:
	_show.start(kind)
	_show.age = age
	return _show


func test_the_reason_comes_from_the_outcome_or_the_refusal() -> void:
	var kinds := HorizonFailure.Kind
	assert_int(HorizonFailure.of_outcome(DialOutcome.Kind.NO_GATE)).is_equal(kinds.NO_ANSWER)
	assert_int(HorizonFailure.of_outcome(DialOutcome.Kind.ORIGIN_REJECTED)).is_equal(
		kinds.NO_ANSWER
	)
	assert_int(HorizonFailure.of_outcome(DialOutcome.Kind.BLOCKED)).is_equal(kinds.BLOCKED)
	assert_int(HorizonFailure.of_outcome(DialOutcome.Kind.LOCK)).is_equal(kinds.NONE)
	assert_int(HorizonFailure.of_outcome(DialOutcome.Kind.HOSTILE_LOCK)).is_equal(kinds.NONE)
	assert_int(HorizonFailure.of_refusal(&"insufficient_charge")).is_equal(kinds.NO_CHARGE)
	assert_int(HorizonFailure.of_refusal(&"insufficient_capacity")).is_equal(kinds.NO_CAPACITY)
	assert_int(HorizonFailure.of_refusal(&"ring_busy")).is_equal(kinds.NONE)


func test_every_show_starts_and_ends_with_an_empty_ring() -> void:
	for moves: bool in [true, false]:
		Settings.set_value(&"display", &"ambient_movement", moves)
		for kind: HorizonFailure.Kind in KINDS:
			assert_float(_at(kind, 0.0).amount()).is_equal_approx(0.0, 0.01)
			assert_float(_at(kind, 1.2).amount()).is_greater(0.3)
			var last: float = HorizonFailure.SECONDS[kind] - 0.001
			assert_float(_at(kind, last).amount()).is_equal_approx(0.0, 0.01)
			assert_bool(_show.advance(0.1)).is_true()
			assert_bool(_show.is_playing()).is_false()


func test_every_show_has_its_sound_and_words() -> void:
	for kind: HorizonFailure.Kind in KINDS:
		assert_object(Audio.bank.get_entry(HorizonFailure.SOUNDS[kind])).is_not_null()
		for key: String in [HorizonFailure.LINES[kind], HorizonFailure.REASONS[kind]]:
			assert_str(tr(key)).is_not_equal(key)


func test_a_wrong_address_never_fills_the_ring() -> void:
	for i: int in 38:
		assert_float(_at(HorizonFailure.Kind.NO_ANSWER, i * 0.1).amount()).is_less(0.6)


func test_low_charge_is_dim_and_low_capacity_is_too_bright_then_trips() -> void:
	assert_float(_at(HorizonFailure.Kind.NO_CHARGE, 2.0).power()).is_less(0.7)
	assert_float(_at(HorizonFailure.Kind.NO_CAPACITY, 1.9).power()).is_greater(1.5)
	assert_float(_show.arcs()).is_greater(0.5)
	(
		assert_float(_at(HorizonFailure.Kind.NO_CAPACITY, HorizonFailure.TRIP_AT + 0.2).amount())
		. is_equal(0.0)
	)
	assert_int(_show.seals()).is_equal(0)


func test_a_blocked_dial_strikes_three_times_and_sets() -> void:
	_show.start(HorizonFailure.Kind.BLOCKED)
	var blows: int = 0
	while _show.is_playing():
		_show.advance(0.05)
		blows += 1 if _show.struck(0.05) else 0
	assert_int(blows).is_equal(3)
	assert_float(_at(HorizonFailure.Kind.BLOCKED, 3.0).set_hard()).is_equal(1.0)


func test_reduced_motion_has_no_blow_lightning_or_flicker() -> void:
	Settings.set_value(&"display", &"ambient_movement", false)
	for kind: HorizonFailure.Kind in KINDS:
		var power: float = _at(kind, 1.0).power()
		for i: int in 20:
			_at(kind, 1.0 + i * 0.05)
			assert_float(_show.power()).is_equal(power)
			assert_float(_show.surge()).is_equal(0.0)
			assert_float(_show.arcs()).is_equal(0.0)
			assert_float(_show.knock()).is_equal(0.0)
