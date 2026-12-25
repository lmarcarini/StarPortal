## The full-screen base's own parts: where the room card stands, its drawer, which rooms need a
## tag, the names on the floors, the rock around the level and the room models of the tray.
## Bible: docs/content/interface-reference.md sections 8 and 11
extends GdUnitTestSuite

const VIEW: Vector2 = Vector2(1920, 1080)
const CARD: Vector2 = Vector2(336, 190)


func test_the_card_stands_beside_its_room_and_clear_of_the_rest() -> void:
	var ring: Rect2 = RingLayout.REGIONS[&"ring"]
	var tray: Rect2 = BaseLayout.REGIONS[&"base_console_tray"]
	var levels: Rect2 = BaseLayout.REGIONS[&"base_levels"]
	for anchor: Vector2 in [
		Vector2(960, 500), Vector2(100, 100), Vector2(1850, 1000), Vector2(-400, 2000)
	]:
		var at: Vector2 = BaseLayout.card_position(anchor, CARD, VIEW)
		var card: Rect2 = Rect2(at, CARD)
		assert_bool(Rect2(Vector2.ZERO, VIEW).encloses(card)).is_true()
		for other: Rect2 in [ring, tray, levels]:
			assert_bool(card.intersects(other)).is_false()
	assert_float(BaseLayout.card_position(Vector2(600, 500), CARD, VIEW).x).is_greater(600.0)
	assert_float(BaseLayout.card_position(Vector2(1500, 500), CARD, VIEW).x).is_less(1500.0)


func test_no_room_no_card_and_the_drawer_opens_under_it() -> void:
	var state: GameState = ConstructionFixture.state()
	var simulation: Simulation = Simulation.new(state)
	SimClock.simulation = simulation
	var card: RoomCard = auto_free(RoomCard.new())
	add_child(card)
	assert_bool(card.visible).is_false()
	var room: RoomState = PowerFixture.first_room(state, &"room_gate")
	card.show_room(room, state.room_defs[room.def_id])
	assert_bool(card.visible).is_true()
	assert_bool(card.is_drawer_open()).is_false()
	card.drawer_key.pressed.emit()
	assert_bool(card.is_drawer_open()).is_true()
	card.show_room(null, null)
	assert_bool(card.visible).is_false()
	SimClock.simulation = null


func test_only_a_room_with_something_to_say_has_a_tag() -> void:
	var tile: PlanTile = PlanTile.new()
	tile.state = &"on"
	tile.slots = 2
	assert_bool(PlanTags.has_news(tile, false)).is_false()
	assert_bool(PlanTags.has_news(tile, true)).is_true()
	tile.power_view = true
	tile.mw = "5 MW"
	assert_bool(PlanTags.has_news(tile, false)).is_true()
	tile.power_view = false
	tile.no_way_in = true
	assert_bool(PlanTags.has_news(tile, false)).is_true()
	tile.no_way_in = false
	for state: StringName in [&"off", &"site"]:
		tile.state = state
		assert_bool(PlanTags.has_news(tile, false)).is_true()


func test_floor_names_fit_their_floors_in_both_languages() -> void:
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for def: DefBase in Registry.get_all_of(RoomDef):
			_assert_name_fits(def as RoomDef)
	TranslationServer.set_locale(before)


func _assert_name_fits(def: RoomDef) -> void:
	var floor_m: Vector2 = Vector2(def.size_cells) * BaseKit.CELL_M
	var words: String = FloorNames3D.best_lines(FloorNames3D.floor_name(def), floor_m)
	assert_str(words).is_not_empty()
	var scale_m: float = FloorNames3D.scale_of(words, floor_m)
	for line: String in words.split("\n"):
		var font: Font = FloorNames3D.FONT
		var width: float = font.get_string_size(line, 0, -1, FloorNames3D.FONT_PX).x
		assert_float(width * scale_m).is_less(floor_m.x)
		for index: int in line.length():
			assert_bool(font.has_char(line.unicode_at(index))).is_true()


func test_the_rock_surrounds_the_level_without_covering_it() -> void:
	var level: Rect2 = Rect2(-4.5, -4.5, 100, 60)
	var slabs: Array[Rect2] = BaseSurround3D.slabs_round(level)
	var area: float = 0.0
	for slab: Rect2 in slabs:
		assert_bool(slab.intersects(level)).is_false()
		area += slab.get_area()
	assert_float(area + level.get_area()).is_equal_approx(
		level.grow(BaseSurround3D.REACH).get_area(), 1.0
	)


func test_every_room_of_the_tray_has_its_model() -> void:
	for id: StringName in BuildPalette.ROOMS:
		(
			assert_bool(ResourceLoader.exists(RoomCardKey.MODEL % id))
			. override_failure_message(id)
			. is_true()
		)
