## Installations in the room panel (M4c-19): the Gate Room offers the Shutter only once it is
## researched (owner playtest 2026-12-10), as an icon key with its name and price; installing
## shows progress and Remove; the plan marks it.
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


func test_hidden_until_researched_then_install_then_remove() -> void:
	var state: GameState = _simulation.state
	var shutter: InstallationDef = state.installation_defs[ShutterRules.DEF_ID]
	var texts: Array[String] = InstallList.offer_text(state, _gate, shutter)
	assert_str(texts[1]).is_equal("Needs research: Iris studies")
	assert_array(InstallList.fitting(state, _gate)).not_contains([shutter])
	var list := InstallList.new()
	add_child(list)
	list.show_room(_gate)
	assert_object(_offer(list, "Shutter")).is_null()
	state.research.done.append(&"iris_studies")
	list.show_room(_gate)
	assert_bool(list.visible).is_true()
	var offer: RefKey = _offer(list, "Shutter")
	assert_object(offer).is_not_null()
	assert_str(offer.icon_id).is_equal("shutter")
	assert_bool(offer.disabled).is_false()
	offer.pressed.emit()
	assert_int(InstallationRules.count(_gate.installations, ShutterRules.DEF_ID)).is_equal(1)
	var installing: Array[String] = _installed_labels(list).filter(
		func(text: String) -> bool: return text.contains("installing 0%")
	)
	assert_array(installing).has_size(1)
	assert_object(_offer(list, "Shutter")).is_null()
	# The Shutter is Gate Room equipment: it takes none of the room's three addon slots.
	var slots: HBoxContainer = list.get_node(^"Slots")
	assert_str((slots.get_child(0) as Label).text).is_equal("ADDON SLOTS 0/3")
	assert_int(slots.get_child_count()).is_equal(4)
	list.free()


func test_every_installation_names_an_icon_that_draws() -> void:
	for def: InstallationDef in _simulation.state.installation_defs.values():
		assert_str(String(def.icon)).override_failure_message(String(def.id)).is_not_empty()
		assert_bool(RefIcons.has(def.icon)).override_failure_message(String(def.id)).is_true()


func test_a_long_name_wraps_and_keeps_remove_inside_a_narrow_panel() -> void:
	_simulation.state.research.done.append(&"iris_studies")
	ConstructionFixture.run(_simulation.state, InstallCommand.create(_gate.id, ShutterRules.DEF_ID))
	var list := InstallList.new()
	list.size = Vector2(300, 0)
	add_child(list)
	list.show_room(_gate)
	var row: HBoxContainer = _installed_rows(list)[0]
	var label: Label = row.get_child(1)
	assert_int(label.autowrap_mode).is_equal(TextServer.AUTOWRAP_WORD_SMART)
	assert_int(label.size_flags_horizontal).is_equal(Control.SIZE_EXPAND_FILL)
	assert_float(row.get_combined_minimum_size().x).is_less_equal(300.0)
	list.free()


# The offer key whose text contains [param name], or null.
func _offer(list: InstallList, name: String) -> RefKey:
	for child: Node in list.get_children():
		if child is HBoxContainer and child.get_child_count() == 2:
			var key: RefKey = child.get_child(0) as RefKey
			if key != null and key.text.contains(name):
				return key
	return null


# The rows of installed items (icon, name, Remove).
func _installed_rows(list: InstallList) -> Array[HBoxContainer]:
	var rows: Array[HBoxContainer] = []
	for child: Node in list.get_children():
		if child is HBoxContainer and child.get_child_count() == 3 and child.get_child(0) is RefKey:
			rows.append(child)
	return rows


func _installed_labels(list: InstallList) -> Array[String]:
	var labels: Array[String] = []
	for row: HBoxContainer in _installed_rows(list):
		labels.append((row.get_child(1) as Label).text)
	return labels
