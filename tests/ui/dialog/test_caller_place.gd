## Tests for the place behind a caller (owner, 2026-12-24): a team on its world, a leader home in
## the Gate hall, the liaison and the unknown caller each in their own place, whose picture shows
## behind a cut-out portrait; and the unknown caller drawn in the staff's art, in shadow.
## Bible: docs/content/portraits.md ("Places behind a caller")
extends GdUnitTestSuite

const WORLD: StringName = &"world_lintel"

var _fixture: DialogueFixture
var _state: GameState


func before_test() -> void:
	_fixture = DialogueFixture.new(self)
	_state = _fixture.state


func after_test() -> void:
	_fixture.dispose()


func _place_of(speaker: StringName) -> StringName:
	return CallerPlace.of(_state, _state.speaker_defs[speaker])


func _renderer() -> PixelPortrait:
	return _fixture.screen.portrait.get_renderer() as PixelPortrait


func test_a_team_and_an_alien_are_on_the_world_they_call_from() -> void:
	ConversationRules.start(_state, TeamContactRules.HAIL_CONVERSATION, &"wormhole", WORLD)
	assert_str(String(_place_of(TeamContactRules.LEADER_SPEAKER))).is_equal(String(WORLD))
	assert_str(String(_place_of(&"speaker_kindred_elder"))).is_equal(String(WORLD))


func test_a_leader_calling_about_a_trip_is_home_in_the_hall() -> void:
	ConversationRules.start(_state, &"conv_find_object", &"wormhole", WORLD)
	_state.conversations.active.trip = 1
	assert_str(String(_place_of(TeamContactRules.LEADER_SPEAKER))).is_equal("hall")


func test_a_leader_at_a_first_meeting_is_still_on_that_world() -> void:
	ConversationRules.start(_state, &"conv_ushen_meeting", &"wormhole", WORLD)
	_state.conversations.active.trip = 1
	assert_str(String(_place_of(TeamContactRules.LEADER_SPEAKER))).is_equal(String(WORLD))


func test_nobody_calling_is_nowhere() -> void:
	assert_str(String(_place_of(TeamContactRules.LEADER_SPEAKER))).is_empty()


func test_every_fixed_place_has_a_picture_of_the_right_size() -> void:
	var places: PlaceBackdrop = auto_free(PlaceBackdrop.new())
	for place: StringName in PortraitDef.PLACES:
		var picture: Texture2D = places.picture_of(_state, place)
		assert_object(picture).override_failure_message(String(place)).is_not_null()
		assert_int(picture.get_width()).is_equal(PortraitRenderer.BACKDROP_SIZE)
		assert_int(picture.get_height()).is_equal(PortraitRenderer.BACKDROP_SIZE)
	assert_object(places.picture_of(_state, &"")).is_null()


func test_the_liaison_sits_in_the_office() -> void:
	_fixture.start(&"conv_committee_briefing", &"phone")
	assert_object(_renderer().backdrop).is_same(load(PlaceBackdrop.DRAWN[&"office"]))
	var corner: Color = _renderer().get_texture().get_image().get_pixel(0, 0)
	assert_float(corner.a).is_equal(0.0)


func test_the_unknown_caller_is_a_staff_portrait_in_a_dark_room() -> void:
	_fixture.start(CallerRules.CONVERSATION, &"phone")
	assert_object(_renderer()).is_not_null()
	assert_bool(_renderer().def.in_shadow).is_true()
	assert_object(_renderer().backdrop).is_same(load(PlaceBackdrop.DRAWN[&"dark_room"]))


func test_a_shadowed_portrait_keeps_its_outline_and_hides_the_face() -> void:
	var record: Dictionary = PixelPortrait.record_of(_state.portrait_defs[&"portrait_caller"])
	var clear: Image = PortraitPainter.paint_figure(record)
	var shadow: Image = PortraitPainter.paint_figure(record, true)
	for y: int in PortraitPainter.SIZE:
		for x: int in PortraitPainter.SIZE:
			if shadow.get_pixel(x, y).a != clear.get_pixel(x, y).a:
				fail("the outline changed at %d, %d" % [x, y])
				return
	for y: int in range(42, 56):
		assert_float(shadow.get_pixel(48, y).get_luminance()).is_less(0.25)


func test_an_unknown_place_is_a_content_error() -> void:
	var portrait := PortraitDef.new()
	portrait.place = &"moon_base"
	assert_int(portrait.get_content_errors({}).size()).is_equal(1)


func test_a_world_picture_is_reduced_to_the_portrait_s_pixels() -> void:
	var image := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.5, 0.5, 0.5))
	var small: Image = PlaceBackdrop.reduced(image)
	assert_int(small.get_width()).is_equal(PortraitRenderer.BACKDROP_SIZE)
	assert_float(small.get_pixel(5, 5).get_luminance()).is_between(0.3, 0.45)
