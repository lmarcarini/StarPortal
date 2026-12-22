## Tests for RefFit and the names it fits: the longest player name (32 characters) stays inside
## the destination screen, the gate monitor and the destination cards (owner playtest 2026-12-22).
## Bible: docs/content/interface-reference.md section 3
extends GdUnitTestSuite

const LONG: String = "THE WINDWARD MARSHES OF WAMMBOWM"
const ONE_WORD: String = "WMWMWMWMWMWMWMWMWMWMWMWMWMWMWMWM"

var _style: RefText = RefText.make(RefText.LABEL, 34, Color.WHITE, 3.0)


func test_shrunk_and_clipped_fit_the_room() -> void:
	for text: String in [LONG, ONE_WORD]:
		var fitted: RefText = RefFit.shrunk(_style, text, 200.0, 20)
		assert_int(fitted.size).is_equal(20)
		var cut: String = RefFit.clipped(fitted, text, 200.0)
		assert_str(cut).ends_with(RefFit.ELLIPSIS)
		assert_float(fitted.width(cut)).is_less_equal(200.0)


func test_a_short_name_is_left_alone() -> void:
	assert_object(RefFit.shrunk(_style, "SILL", 200.0, 20)).is_same(_style)
	assert_str(RefFit.clipped(_style, "SILL", 200.0)).is_equal("SILL")


func test_the_destination_screen_takes_the_longest_name() -> void:
	var small: RefText = RefText.make(RefText.LABEL, 20, Color.WHITE, 1.5)
	var lines: PackedStringArray = DestinationMonitor.title_lines(LONG, 184.0)
	assert_int(lines.size()).is_equal(2)
	for line: String in lines:
		assert_float(small.width(line)).is_less_equal(184.0)
	var word: String = DestinationMonitor.title_lines(ONE_WORD, 184.0)[0]
	var style: RefText = DestinationMonitor.fitted_style(word, 184.0)
	assert_float(style.width(word)).is_less_equal(184.0)
	assert_int(DestinationMonitor.title_lines("SILL", 184.0).size()).is_equal(1)


func test_wrapped_keeps_every_word_that_fits() -> void:
	var small: RefText = RefText.make(RefText.LABEL, 18, Color.WHITE)
	var lines: PackedStringArray = RefFit.wrapped(small, "OPEN · UNNAMED LOCATION", 145.0, 3)
	assert_str(" ".join(lines)).is_equal("OPEN · UNNAMED LOCATION")
	for line: String in lines:
		assert_float(small.width(line)).is_less_equal(145.0)
