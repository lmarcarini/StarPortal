## The plan's room states and the type icons (the painting moved to the 3D view, M16-19).
## Bible: docs/content/interface-pass.md section 5 (The plan)
extends GdUnitTestSuite


func _def(id: StringName) -> RoomDef:
	return Registry.get_def(id) as RoomDef


func _room(def_id: StringName) -> RoomState:
	var room := RoomState.new()
	room.id = &"r1"
	room.def_id = def_id
	return room


func test_states_site_coming_down_on_and_off() -> void:
	var lab: RoomDef = _def(&"room_research_lab")
	var room: RoomState = _room(&"room_research_lab")
	assert_str(String(BasePlanPainter.state_of(room, lab))).is_equal("on")
	room.powered_on = false
	assert_str(String(BasePlanPainter.state_of(room, lab))).is_equal("off")
	room.build_ticks_left = 10
	assert_str(String(BasePlanPainter.state_of(room, lab))).is_equal("site")
	room.build_ticks_left = 0
	room.demolish_ticks_left = 5
	assert_str(String(BasePlanPainter.state_of(room, lab))).is_equal("coming_down")


func test_a_room_with_no_switch_is_drawn_on() -> void:
	var quarters: RoomDef = _def(&"room_lift")
	var room: RoomState = _room(&"room_lift")
	room.powered_on = false
	assert_str(String(BasePlanPainter.state_of(room, quarters))).is_equal("on")


func test_every_room_type_but_the_corridor_has_an_icon() -> void:
	for def: DefBase in Registry.get_all_of(RoomDef):
		var id: StringName = def.id
		if id == StartingBase.CORRIDOR_DEF:
			continue
		assert_bool(RoomIcon.has_icon(id)).override_failure_message(String(id)).is_true()
