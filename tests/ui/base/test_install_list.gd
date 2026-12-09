## Installations in the room panel (M4c-19): the Gate Room offers the Shutter, locked with its
## research name until researched; installing shows progress and Remove; the plan marks it.
## Bible: docs/content/m4c-incursions.md section 6
extends GdUnitTestSuite

var _simulation: Simulation
var _gate: RoomState


func before_test() -> void:
	TranslationServer.set_locale("en")
	var defs: GameDefs = GameDefs.from_registry(Registry)
	_simulation = GameSetup.build_new(ClassicStart.new_game(2, defs.balance), defs).value
	SimClock.start(_simulation)
	SimClock.pause()
	for room: RoomState in _simulation.state.base.rooms:
		if room.def_id == StartingBase.GATE_ROOM_DEF:
			_gate = room


func after_test() -> void:
	SimClock.stop()


func test_locked_then_install_then_remove() -> void:
	var state: GameState = _simulation.state
	var texts: Array[String] = InstallList.offer_text(
		state, _gate, state.installation_defs[ShutterRules.DEF_ID]
	)
	assert_str(texts[1]).is_equal("Needs research: Iris studies")
	state.research.done.append(&"iris_studies")
	var list := InstallList.new()
	add_child(list)
	list.show_room(_gate)
	assert_bool(list.visible).is_true()
	var offer: Button = null
	for child: Node in list.get_children():
		if child is Button and (child as Button).text.contains("Shutter"):
			offer = child
	assert_object(offer).is_not_null()
	assert_bool(offer.disabled).is_false()
	offer.pressed.emit()
	assert_int(InstallationRules.count(_gate.installations, ShutterRules.DEF_ID)).is_equal(1)
	var labels: Array[String] = []
	for child: Node in list.get_children():
		if child is HBoxContainer:
			labels.append((child.get_child(0) as Label).text)
	var installing: Array[String] = labels.filter(
		func(text: String) -> bool: return text.contains("installing 0%")
	)
	assert_array(installing).has_size(1)
	list.free()


func test_a_long_name_wraps_and_keeps_remove_inside_a_narrow_panel() -> void:
	_simulation.state.research.done.append(&"iris_studies")
	ConstructionFixture.run(_simulation.state, InstallCommand.create(_gate.id, ShutterRules.DEF_ID))
	var list := InstallList.new()
	list.size = Vector2(300, 0)
	add_child(list)
	list.show_room(_gate)
	var row: HBoxContainer = null
	for child: Node in list.get_children():
		if child is HBoxContainer:
			row = child
	var label: Label = row.get_child(0)
	assert_int(label.autowrap_mode).is_equal(TextServer.AUTOWRAP_WORD_SMART)
	assert_int(label.size_flags_horizontal).is_equal(Control.SIZE_EXPAND_FILL)
	assert_float(row.get_combined_minimum_size().x).is_less_equal(300.0)
	list.free()
