## Tests for DIAL after the address is corrected on the alien panel: it dials the address as it was
## left on the panel, nothing while that is incomplete, and never swaps out a destination card.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Composing)
extends GdUnitTestSuite

const Fixture := preload("res://tests/ui/gate_room_fixture.gd")
const VIEW: PackedScene = preload("res://src/ui/station/gate/gate_station_view.tscn")

var _simulation: Simulation = null
var _holder: Control = null
var _view: GateStationView = null


func before_test() -> void:
	_simulation = Fixture.simulation()
	SimClock.start(_simulation)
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


func _panel() -> AlienPanel:
	return _view.get_alien_panel()


func _state() -> GameState:
	return _simulation.state


## Composes [param address] on the panel and presses the sphere.
func _dial_on_panel(address: GateAddress) -> void:
	_view.open_alien_panel()
	for glyph: int in address.coordinates:
		_panel().press_glyph(glyph)
	(_panel().find_child("DialKey", true, false) as DialSphere).pressed.emit()


## Corrects the first glyph of [param address] on the panel to one the address does not use.
func _correct_first_glyph(address: GateAddress) -> void:
	_panel().clear_seal(0)
	for glyph: int in GateAddress.GLYPH_COUNT:
		if not glyph in address.seals():
			_panel().press_glyph(glyph)
			return


## DIAL took the address as it was before it was corrected (playtest 2026-12-31).
func test_dial_uses_the_address_as_corrected_on_the_panel() -> void:
	var address: GateAddress = Fixture.address_for(_state(), DialOutcome.Kind.LOCK)
	_dial_on_panel(address)
	_panel().finish_lock()
	_simulation.submit(CloseWormholeCommand.new())
	_view.open_alien_panel()
	_correct_first_glyph(address)
	var corrected: GateAddress = _panel().get_address()
	assert_bool(corrected.equals(address)).is_false()
	_panel().close()
	assert_bool(_view.get_console().get_destination().address.equals(corrected)).is_true()
	_view.open_alien_panel()
	_panel().clear_seal(0)
	_panel().close()
	assert_object(_view.get_console().get_destination()).is_null()


## A destination card stays chosen when the panel is only looked at.
func test_closing_the_panel_keeps_a_chosen_destination() -> void:
	var address: GateAddress = Fixture.address_for(_state(), DialOutcome.Kind.LOCK)
	var chosen: GateDestination = GateDestination.of(address, "Somewhere")
	_view.get_console().select_destination(chosen)
	_view.open_alien_panel()
	_correct_first_glyph(address)
	_panel().close()
	assert_object(_view.get_console().get_destination()).is_same(chosen)
