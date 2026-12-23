## Tests for the location record's links (M11-06; M18-07): a destination card's RECORD key (Open
## record) opens the world's folder on the Office desk, and the folder's **DIAL** opens the Gate
## with the world chosen and dials it while the Ring is free; a world the Address Book does not
## hold greys Dial.
## Bible: docs/content/location-record.md section 5 (the record)
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const UiInput := preload("res://tests/ui/fixtures/ui_input.gd")
const SWITCHER_SCENE: String = "res://src/ui/views/view_switcher.tscn"

var _root: Control = null
var _switcher: ViewSwitcher = null
var _simulation: Simulation = null


func before_test() -> void:
	var game: GameState = Fixture.state()
	var galaxy: GalaxyCatalogue = game.galaxy
	var address: GateAddress = galaxy.address_of(Fixture.WORLD_ID, galaxy.home().origin_glyph)
	var entry := AddressEntry.create(address.key(), AddressEntry.Source.DIALED, &"")
	entry.world_id = Fixture.WORLD_ID
	game.address_book.entries.append(entry)
	_simulation = Fixture.simulation(game)
	EventBus.bind_simulation(_simulation)
	_root = Control.new()
	_root.size = Vector2(1280, 680)
	_switcher = (load(SWITCHER_SCENE) as PackedScene).instantiate() as ViewSwitcher
	_root.add_child(_switcher)
	scene_runner(_root)
	_switcher.setup(_simulation)
	await UiInput.settle(_root)


func after_test() -> void:
	EventBus.bind_simulation(null)
	if is_instance_valid(_root):
		_root.free()


func _station() -> GateStationView:
	return _switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView


func _office() -> OfficeView:
	return _switcher.get_view(ViewSwitcher.OFFICE) as OfficeView


func _record() -> LocationRecordPanel:
	return _office().location_desk.get_record()


func _card() -> DestinationCard:
	for card: DestinationCard in _station().get_rack().get_cards():
		if card.get_destination().world_id == Fixture.WORLD_ID:
			return card
	return null


## The card's RECORD key shows with the card's hover keys and opens the folder on the desk.
func test_open_record_from_the_card() -> void:
	_switcher.show_view(ViewSwitcher.GATE_ROOM)
	await UiInput.settle(_root)
	var card: DestinationCard = _card()
	assert_object(card).is_not_null()
	card.grab_focus()
	await UiInput.settle(_root)
	assert_bool(card.get_record_key().visible).is_true()
	card.get_record_key().pressed.emit()
	await UiInput.settle(_root)
	assert_str(String(_switcher.current_view_id())).is_equal("office")
	assert_str(String(_record().get_world_id())).is_equal(String(Fixture.WORLD_ID))
	assert_bool(_office().location_desk.get_tabs()[0].is_open()).is_true()


## Dial in the record opens the Gate with the world chosen and dials it.
func test_dial_from_the_record() -> void:
	ViewRequests.record(Fixture.WORLD_ID, _switcher)
	await UiInput.settle(_root)
	var dial: Button = _record().get_dial_button()
	assert_bool(dial.disabled).is_false()
	await UiInput.click(dial)
	assert_str(String(_switcher.current_view_id())).is_equal("gate_room")
	var chosen: GateDestination = _station().get_console().get_destination()
	assert_str(String(chosen.world_id)).is_equal(String(Fixture.WORLD_ID))
	assert_int(_simulation.state.gate.mode).is_equal(GateState.RingMode.DIALING)


## Dial while a wormhole is open only chooses the world: it never closes the wormhole.
func test_dial_while_busy_only_chooses() -> void:
	_simulation.state.gate.mode = GateState.RingMode.LOCKED
	ViewRequests.dial(Fixture.WORLD_ID, _switcher)
	await UiInput.settle(_root)
	assert_int(_simulation.state.gate.mode).is_equal(GateState.RingMode.LOCKED)
	var chosen: GateDestination = _station().get_console().get_destination()
	assert_str(String(chosen.world_id)).is_equal(String(Fixture.WORLD_ID))


## A world the Address Book does not hold greys Dial with the reason.
func test_dial_greyed_without_an_address() -> void:
	_simulation.state.address_book.entries.clear()
	_switcher.setup(_simulation)
	_office().open_record(Fixture.WORLD_ID)
	assert_bool(_record().get_dial_button().disabled).is_true()
	assert_str(_record().get_dial_button().tooltip_text).is_equal("RECORD_DIAL_NO_ADDRESS")


## WORLD REPORT on the team report closes it, releases the clock and opens the folder.
func test_world_report_from_the_team_report() -> void:
	_switcher.show_view(ViewSwitcher.GATE_ROOM)
	await UiInput.settle(_root)
	EventBus.team_lost.emit(Fixture.WORLD_ID, &"overdue")
	await UiInput.settle(_root)
	var report: TeamReportScreen = _station().get_team_report()
	assert_bool(report.visible).is_true()
	report.get_action(&"gate").pressed.emit()
	await UiInput.settle(_root)
	assert_bool(report.visible).is_false()
	assert_str(String(_switcher.current_view_id())).is_equal("office")
	assert_str(String(_record().get_world_id())).is_equal(String(Fixture.WORLD_ID))
