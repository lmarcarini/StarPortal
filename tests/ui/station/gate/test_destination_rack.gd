## Tests for the destination rack: every Address Book entry is a card (a noted, never dialled
## one shows its glyphs), selecting a card fills the console as loading an entry did, the
## order puts pinned and team worlds first, the filter cycles, a flip shows the report, and
## the rack stays clear of the Ring.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Destinations)
extends GdUnitTestSuite

const Fixture := preload("res://tests/ui/gate_room_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null


func before_test() -> void:
	_simulation = Fixture.simulation()
	SimClock.start(_simulation)
	for kind: int in [DialOutcome.Kind.HOSTILE_LOCK, DialOutcome.Kind.LOCK]:
		_simulation.submit(DialCommand.create(Fixture.address_for(_simulation.state, kind)))
		for i: int in _simulation.state.balance.dial_duration_ticks + 1:
			_simulation.advance_tick()
		_simulation.submit(CloseWormholeCommand.new())
	var noted: GateAddress = Fixture.address_for(_simulation.state, DialOutcome.Kind.BLOCKED)
	_simulation.state.address_book.entries.append(
		AddressEntry.create(noted.key(), AddressEntry.Source.DOCUMENT, &"doc_x")
	)
	_holder = Control.new()
	_holder.size = Vector2(1920, 1080)
	_holder.theme = UiThemeBuilder.build(1.0)
	add_child(_holder)
	_view = VIEW.instantiate() as GateStationView
	_holder.add_child(_view)
	_view.setup(_simulation)


func after_test() -> void:
	SimClock.stop()
	_holder.free()


func test_every_entry_is_a_card() -> void:
	var cards: Array[DestinationCard] = _view.get_rack().get_cards()
	assert_int(cards.size()).is_equal(_simulation.state.address_book.entries.size())
	var last: DestinationCard = cards[cards.size() - 1]
	assert_str(last.get_destination().title).is_empty()


func test_select_fills_console() -> void:
	var card: DestinationCard = _view.get_rack().get_cards()[0]
	card.pressed.emit()
	var chosen: GateDestination = _view.get_console().get_destination()
	assert_str(chosen.address.key()).is_equal(card.get_key())
	_view.get_console().press_main_key()
	assert_int(_simulation.state.gate.mode).is_equal(GateState.RingMode.DIALING)


func test_order_and_pin() -> void:
	var cards: Array[DestinationCard] = _view.get_rack().get_cards()
	var last_key: String = cards[cards.size() - 1].get_key()
	cards[cards.size() - 1].pin_toggled.emit(cards[cards.size() - 1])
	assert_str(_view.get_rack().get_cards()[0].get_key()).is_equal(last_key)


func test_filter_cycles() -> void:
	var rack: DestinationRack = _view.get_rack()
	rack.cycle_filter()
	assert_int(rack.get_filter()).is_equal(DestinationText.Filter.TEAM)
	assert_int(rack.get_cards().size()).is_equal(0)
	rack.cycle_filter()
	assert_int(rack.get_cards().size()).is_equal(1)


func test_flip_shows_report() -> void:
	var card: DestinationCard = _view.get_rack().get_cards()[0]
	card.flipped.emit(card)
	assert_bool(_view.get_report_card().visible).is_true()


func test_hostile_icon() -> void:
	var icons: Array[StringName] = []
	for card: DestinationCard in _view.get_rack().get_cards():
		icons.append_array(card.get_destination().icons)
	assert_array(icons).contains([&"threat"])


func test_the_chosen_card_rises_and_the_open_one_says_so() -> void:
	var rack: DestinationRack = _view.get_rack()
	var card: DestinationCard = rack.get_cards()[0]
	card.pressed.emit()
	assert_object(rack.get_selected()).is_same(card.get_destination())
	assert_bool(card.is_open).is_false()
	_simulation.state.gate.mode = GateState.RingMode.LOCKED
	_simulation.state.gate.connected_world_id = card.get_destination().world_id
	rack._process(0.0)
	assert_bool(card.is_open).is_true()


func test_a_card_says_when_it_was_dialled() -> void:
	var state: GameState = _simulation.state
	var entry := AddressEntry.new()
	assert_str(DestinationText.last_line(entry, state)).is_equal(tr(&"STATION_DEST_NEVER"))
	entry.last_dialed_tick = state.clock.tick
	assert_str(DestinationText.last_line(entry, state)).is_equal(tr(&"STATION_DEST_TODAY"))
	state.clock.tick += TimeMath.TICKS_PER_DAY * 2
	assert_str(DestinationText.last_line(entry, state)).contains("2")


func test_an_arrow_shows_only_where_there_is_more() -> void:
	var rack: DestinationRack = _view.get_rack()
	var back: RefKey = rack.find_child("Back", false, false) as RefKey
	var on: RefKey = rack.find_child("On", false, false) as RefKey
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(on.visible).is_false()
	for i: int in 6:
		var glyphs: Array[int] = [1, 2, 3, 4, 5, 6 + i]
		_simulation.state.address_book.entries.append(
			AddressEntry.create(
				GateAddress.create(glyphs, 0).key(), AddressEntry.Source.DOCUMENT, &"d"
			)
		)
	rack.rebuild()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(on.visible).is_true()
	assert_bool(back.visible).is_false()
	rack.step(1)
	await get_tree().process_frame
	assert_bool(back.visible).is_true()


func test_the_glyphs_stay_inside_the_photo() -> void:
	var card: DestinationCard = _view.get_rack().get_cards()[0]
	await get_tree().process_frame
	await get_tree().process_frame
	var icons: Array[Node] = card.find_children("*", "GlyphIcon", true, false)
	assert_int(icons.size()).is_equal(card.get_destination().address.coordinates.size())
	var photo: Rect2 = DestinationCard.PHOTO
	photo.position += DestinationCard.PAPER.position + card.global_position
	for icon: Control in icons:
		assert_bool(photo.encloses(icon.get_global_rect())).is_true()


func test_rack_clear_of_ring() -> void:
	_view._layout()
	var ring_right: float = _view.get_station().anchor(&"ring_outer").x
	ring_right += _view.get_station().radius(&"ring_outer")
	assert_float(_view.get_rack().position.x).is_greater(ring_right)


func _fail_a_guess() -> AddressEntry:
	var guess: GateAddress = Fixture.address_for(_simulation.state, DialOutcome.Kind.NO_GATE)
	var entry: AddressEntry = AddressEntry.create(guess.key(), AddressEntry.Source.DIALED, &"")
	entry.last_outcome = DialOutcome.Kind.NO_GATE
	entry.last_dialed_tick = 1
	_simulation.state.address_book.entries.append(entry)
	_view.get_rack().rebuild()
	return entry


## Owner playtest 2026-12-27: a guess that reached nothing is not among the leads; its own list
## has it, and pinning brings it back.
func test_failed_guesses_have_their_own_list() -> void:
	var rack: DestinationRack = _view.get_rack()
	var key: RefKey = rack.find_child("FailedKey", true, false) as RefKey
	assert_bool(key.visible).is_false()
	var leads: int = rack.get_cards().size()
	var entry: AddressEntry = _fail_a_guess()
	assert_int(rack.get_cards().size()).is_equal(leads)
	assert_bool(key.visible).is_true()
	key.pressed.emit()
	assert_int(rack.get_cards().size()).is_equal(1)
	assert_str(rack.get_cards()[0].get_key()).is_equal(entry.address_key)
	key.pressed.emit()
	assert_int(rack.get_cards().size()).is_equal(leads)
	assert_bool(rack.select_key(entry.address_key)).is_true()
	assert_bool(rack.is_showing_failed()).is_true()
	entry.pinned = true
	rack.rebuild()
	assert_bool(rack.is_showing_failed()).is_false()
	assert_int(rack.get_cards().size()).is_equal(leads + 1)


## The title, the failed key, the locker and NEW ADDRESS never cover each other, in any language.
func test_the_keys_over_the_cards_keep_clear() -> void:
	var real: String = TranslationServer.get_locale()
	StoryRulesItems.give_artefact(_simulation.state, &"artefact_plain")
	_fail_a_guess()
	var rack: DestinationRack = _view.get_rack()
	var locker: GateLocker = _view.get_locker()
	locker.get_order_key().visible = true
	for locale: String in ["en", "pt_BR"]:
		TranslationServer.set_locale(locale)
		for _list: int in 2:
			rack.toggle_failed()
			await get_tree().process_frame
			await get_tree().process_frame
			var failed: Rect2 = (rack.find_child("FailedKey", true, false) as Control).get_rect()
			var fresh: Rect2 = (rack.find_child("NewAddress", true, false) as Control).get_rect()
			var left: float = locker.position.x - rack.position.x
			assert_float(left).is_greater_equal(failed.end.x)
			assert_float(left + locker.size.x + 8.0).is_less_equal(fresh.position.x)
	TranslationServer.set_locale(real)


## Owner playtest 2027-01-02: a location named on the Drone's screen stayed "Unnamed location" on
## its card. A new name shows at once, on the card and on the main key of the chosen destination.
func test_a_new_name_shows_on_the_card_and_the_console() -> void:
	var rack: DestinationRack = _view.get_rack()
	var world: StringName = Fixture.DialFixture.OPEN_ID
	assert_bool(rack.select_world(world)).is_true()
	_simulation.submit(RenameWorldCommand.create(world, "New Eden"))
	if not _simulation.state.clock.is_paused:
		_simulation.advance_tick()
	var titles: Array[String] = []
	for card: DestinationCard in rack.get_cards():
		if card.get_destination().world_id == world:
			titles.append(card.get_destination().title)
			assert_bool(card.button_pressed).is_true()
	assert_array(titles).is_equal(["New Eden"])
	assert_str(_view.get_console().leads_to(MainKeyRules.Mode.DIAL)).is_equal("New Eden")
