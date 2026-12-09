extends GdUnitTestSuite
## The two laboratories' dressing (M16-18): about a third of the floor furnished, benches in the
## Bio Lab, rigs with a ring inside each in the Xenotech Lab.

var _kit: PropKit = PropKit.new()


func _pieces(id: StringName) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for prop: Dressing.Prop in Dressing.load_for(id).props:
		out[prop.piece] = out.get(prop.piece, 0) + 1
	return out


func _def(id: StringName) -> RoomDef:
	for def: DefBase in Registry.get_all_of(RoomDef):
		if def.id == id:
			return def as RoomDef
	return null


func test_the_labs_are_furnished_to_about_a_third_of_the_floor() -> void:
	for id: StringName in [&"room_bio_lab", &"room_xenotech_lab"]:
		var def: RoomDef = _def(id)
		var room := RoomState.new()
		room.def_id = id
		room.origin = Vector2i(3, 2)
		room.build_ticks_left = 0
		var covered: float = 0.0
		var placed: Dictionary[StringName, Array] = DressingRules.place(
			room, def, Dressing.load_for(id)
		)
		for piece: StringName in placed:
			for xf: Transform3D in placed[piece]:
				covered += DressingRules.floor_rect(xf, _kit.bounds(piece)).get_area()
		var area: float = def.size_cells.x * def.size_cells.y * 9.0
		(
			assert_float(covered / area)
			. override_failure_message("%s: %s of the floor" % [id, covered / area])
			. is_between(0.25, 0.38)
		)


func test_the_labs_are_told_apart_by_their_main_props() -> void:
	var bio: Dictionary[StringName, int] = _pieces(&"room_bio_lab")
	var xeno: Dictionary[StringName, int] = _pieces(&"room_xenotech_lab")
	assert_int(bio.get(PropGenLab.BENCH, 0)).is_greater(6)
	assert_int(bio.get(PropGenLab.CABINET, 0)).is_greater(1)
	assert_int(bio.get(PropGenLab.RIG, 0)).is_equal(0)
	assert_int(xeno.get(PropGenLab.RIG, 0)).is_greater(2)


func test_every_rig_holds_a_small_ring() -> void:
	var xeno: Dictionary[StringName, int] = _pieces(&"room_xenotech_lab")
	assert_int(xeno.get(PropGen.RING, 0)).is_equal(xeno.get(PropGenLab.RIG, 0))
	for prop: Dressing.Prop in Dressing.load_for(&"room_xenotech_lab").props:
		if prop.piece == PropGen.RING:
			assert_float(prop.scale.x).is_equal_approx(PropGenLab.RIG_RING_SCALE, 0.001)
			assert_float(prop.y).is_equal_approx(PropGenLab.RIG_RING_Y, 0.001)
