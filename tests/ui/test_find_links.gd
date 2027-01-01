## Tests for the rows of what a team brought back (owner, 2026-12-24): each names the thing and
## where it is, and pressing one closes the report and goes there: an address chosen on the
## Gate's rack (whatever its filter, and out of the portal view), a paper open in the Archive, a
## specimen in Holding, anything else the location's folder. The report waits for the leader's
## call to end. The player's own wrong guesses never stand above a new address.
## Bible: docs/content/interface-rethink.md section 4 (Teams come home)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const UiInput := preload("res://tests/ui/fixtures/ui_input.gd")
const SWITCHER_SCENE: String = "res://src/ui/views/view_switcher.tscn"
const PAPER: StringName = &"doc_mark_stillwater"
const SETTING: StringName = &"auto_open_team_report"

var _root: Control = null
var _switcher: ViewSwitcher = null
var _simulation: Simulation = null
var _key: String = ""
var _was_on: bool = true
var _locale: String = ""


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_was_on = Settings.get_bool(&"gameplay", SETTING)
	Settings.set_value(&"gameplay", SETTING, true)
	var game: GameState = Fixture.state()
	var galaxy: GalaxyCatalogue = game.galaxy
	_key = galaxy.address_of(Fixture.WORLD_ID, galaxy.home().origin_glyph).key()
	game.address_book.entries.append(AddressEntry.create(_key, AddressEntry.Source.CONSOLE, &""))
	game.archive.received.append(PAPER)
	var defs: GameDefs = GameDefs.from_registry(Registry)
	for artefact: ArtefactDef in defs.artefacts:
		game.artefact_defs[artefact.id] = artefact
	for conversation: ConversationDef in defs.conversations:
		game.conversation_defs[conversation.id] = conversation
	# A named location: the report's rows lead out at once.
	game.worlds.names[Fixture.WORLD_ID] = "Verdant"
	_simulation = Fixture.simulation(game)
	EventBus.bind_simulation(_simulation)
	SimClock.start(_simulation)
	_root = Control.new()
	_root.size = Vector2(1920, 1080)
	_switcher = (load(SWITCHER_SCENE) as PackedScene).instantiate() as ViewSwitcher
	_root.add_child(_switcher)
	scene_runner(_root)
	_switcher.setup(_simulation)
	_switcher.show_view(ViewSwitcher.GATE_ROOM)
	await UiInput.settle(_root)


func after_test() -> void:
	Settings.set_value(&"gameplay", SETTING, _was_on)
	TranslationServer.set_locale(_locale)
	SimClock.stop()
	EventBus.bind_simulation(null)
	if is_instance_valid(_root):
		_root.free()


func _station() -> GateStationView:
	return _switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView


func _report() -> TeamReportScreen:
	return _station().get_team_report()


## A team comes home with one of everything.
func _come_home() -> void:
	var state: GameState = _simulation.state
	var leader: PersonState = state.staff.people[0]
	var page := TripPage.new()
	page.number = 7
	page.world_id = Fixture.WORLD_ID
	page.purpose = ExpeditionState.Purpose.ARCHAEOLOGICAL
	page.ended_tick = state.clock.tick
	page.outcome = "success"
	page.people = [{"id": String(leader.id), "name": leader.name, "role": String(leader.role)}]
	page.brought = [
		TripFinds.find(TripFinds.PAPER, PAPER),
		TripFinds.find(TripFinds.ADDRESS, StringName(_key)),
		TripFinds.find(TripFinds.LEAD, Fixture.ANCHOR_ID),
		{"kind": TripFinds.SPECIMENS, "id": "animals", "n": 2},
	]
	state.expeditions.trips.append(page)
	var summary: Dictionary = {
		"purpose": page.purpose,
		"success": true,
		"early": false,
		"team": [leader.name],
		"days": 1,
		"specimens": 2,
		"found": [&"list", &"eye"],
	}
	EventBus.team_debrief.emit(Fixture.WORLD_ID, summary)


func _row(kind: String) -> DebriefFindRow:
	return _row_in(_report().get_sheet().get_short(), kind)


## The row of [param kind] under [param root] (the short screen or the details).
func _row_in(root: Node, kind: String) -> DebriefFindRow:
	for node: Node in root.find_children("*", "DebriefFindRow", true, false):
		var row: DebriefFindRow = node as DebriefFindRow
		if row.find["kind"] == kind:
			return row
	return null


func _press(kind: String) -> void:
	_come_home()
	await UiInput.settle(_root)
	assert_bool(_report().visible).is_true()
	await UiInput.click(_row(kind))
	assert_bool(_report().visible).is_false()


func test_each_row_says_what_and_where() -> void:
	_come_home()
	await UiInput.settle(_root)
	var lead: DebriefFindRow = _row(TripFinds.LEAD)
	assert_str(lead.get_line("Title")).starts_with("Seen: ")
	var words: Label = lead.find_child("Title", true, false) as Label
	assert_float(lead.size.x).is_greater(words.get_minimum_size().x)
	var details: DebriefDetails = _report().get_sheet().get_details()
	var address: DebriefFindRow = _row_in(details, TripFinds.ADDRESS)
	assert_str(address.get_line("Title")).contains(AddressCode.of_key(_key))
	assert_str(address.get_line("Place")).contains("Destinations").contains("Never dialed")
	assert_str(_row_in(details, TripFinds.PAPER).get_line("Place")).contains("Documents")
	assert_str(_row_in(details, TripFinds.LEAD).get_line("Place")).is_not_empty()
	assert_str(_row_in(details, TripFinds.SPECIMENS).get_line("Title")).contains("2")
	# The vague chips say nothing the rows do not.
	for chip: String in ["Found_list", "Found_eye", "Found_specimen"]:
		assert_object(_report().get_sheet().find_child(chip, true, false)).is_null()


func test_an_address_is_chosen_on_the_rack() -> void:
	_simulation.state.gate.mode = GateState.RingMode.LOCKED
	_station().portal.open()
	await _press(TripFinds.ADDRESS)
	assert_bool(_station().portal.visible).is_false()
	assert_str(String(_switcher.current_view_id())).is_equal("gate_room")
	var chosen: GateDestination = _station().get_console().get_destination()
	assert_object(chosen).is_not_null()
	assert_str(chosen.address.key()).is_equal(_key)


func test_a_paper_opens_in_the_archive() -> void:
	await _press(TripFinds.PAPER)
	assert_str(String(_switcher.current_view_id())).is_equal("archive")
	assert_bool(_simulation.state.archive.is_read(PAPER)).is_true()


func test_a_specimen_opens_holding_and_a_lead_the_folder() -> void:
	await _press(TripFinds.SPECIMENS)
	assert_bool(_station().get_locker().get_screen().visible).is_true()
	_station().get_locker().get_screen().close()
	await _press(TripFinds.LEAD)
	assert_str(String(_switcher.current_view_id())).is_equal("office")


func test_the_report_waits_for_the_call() -> void:
	var state: GameState = _simulation.state
	(
		assert_bool(
			ConversationRules.start(state, &"conv_find_paper", &"wormhole", Fixture.WORLD_ID)
		)
		. is_true()
	)
	_come_home()
	await UiInput.settle(_root)
	assert_bool(_report().visible).is_false()
	ConversationRules.finish(state, false)
	EventBus.conversation_ended.emit(0, false)
	assert_bool(_report().visible).is_true()


## Owner playtest 2026-12-27: a wrong guess is not among the leads at all; it has its own list.
func test_wrong_guesses_stay_out_of_the_leads() -> void:
	var guess := AddressEntry.create("1-2-3-4-5-6-7-2", AddressEntry.Source.DIALED, &"")
	guess.last_dialed_tick = 500
	guess.last_outcome = DialOutcome.Kind.NO_GATE
	_simulation.state.address_book.entries.push_front(guess)
	_station().get_rack().rebuild()
	var cards: Array[DestinationCard] = _station().get_rack().get_cards()
	assert_str(cards[0].get_key()).is_equal(_key)
	for card: DestinationCard in cards:
		assert_str(card.get_key()).is_not_equal(guess.address_key)
	_station().get_rack().toggle_failed()
	cards = _station().get_rack().get_cards()
	assert_int(cards.size()).is_equal(1)
	assert_str(cards[0].get_key()).is_equal(guess.address_key)
