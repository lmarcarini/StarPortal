extends GdUnitTestSuite
## Dressing, DressingRules and BaseDressing3D (M16-14): every dressing file is well formed, its
## props stay inside the footprint (clear of the walls) for every allowed rotation, it has as many
## work spots as the room has staff slots and none stands inside a prop, rooms turn their props
## with them, and only built rooms are drawn.

## Closest a prop may come to a footprint edge, metres (a wall or a door frame is up to this deep).
const WALL_CLEAR: float = 0.2
## Pieces a person sits on, so a work spot is meant to be inside them.
const SEATS: Array[StringName] = [&"prop_chair"]

var _kit: PropKit = PropKit.new()
var _defs: Dictionary = {}


func before_test() -> void:
	_defs = {}
	for def: DefBase in Registry.get_all_of(RoomDef):
		_defs[def.id] = def


func _def(id: StringName) -> RoomDef:
	var def: Variant = _defs.get(id)
	if def is RoomDef:
		return def
	return null


func _room(id: StringName, rotated: bool = false, built: bool = true) -> RoomState:
	var room := RoomState.new()
	room.id = &"room_t"
	room.def_id = id
	room.level = 1
	room.origin = Vector2i(3, 2)
	room.rotated = rotated
	room.build_ticks_left = 0 if built else 5
	return room


func _rects(room: RoomState, dressing: Dressing) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var placed: Dictionary[StringName, Array] = DressingRules.place(
		room, _def(room.def_id), dressing
	)
	for piece: StringName in placed:
		for xf: Transform3D in placed[piece]:
			out.append(DressingRules.floor_rect(xf, _kit.bounds(piece)))
	return out


func _area(room: RoomState) -> Rect2:
	var cells: Rect2i = BaseRules.footprint(room, _def(room.def_id))
	var corner: Vector3 = DressingRules.corner(room)
	return Rect2(corner.x, corner.z, cells.size.x * BaseKit.CELL_M, cells.size.y * BaseKit.CELL_M)


func test_the_four_rooms_have_dressing() -> void:
	for id: StringName in [&"room_control", &"room_gate", &"room_research_lab", &"room_workshop"]:
		assert_bool(Dressing.ids().has(id)).is_true()


func test_the_batch_b_rooms_have_dressing() -> void:
	for id: StringName in [
		&"room_quarters", &"room_infirmary", &"room_personnel_office", &"room_ready_room"
	]:
		assert_bool(Dressing.ids().has(id)).is_true()


func test_quarters_has_one_bunk_per_two_beds() -> void:
	var bunks: int = 0
	for prop: Dressing.Prop in Dressing.load_for(&"room_quarters").props:
		if prop.piece == PropGenFurniture.BUNK:
			bunks += 1
	assert_int(bunks).is_equal(ceili(_def(&"room_quarters").beds / 2.0))


func test_batch_b_rooms_are_furnished_to_about_a_third_of_the_floor() -> void:
	for id: StringName in [
		&"room_quarters", &"room_infirmary", &"room_personnel_office", &"room_ready_room"
	]:
		var room: RoomState = _room(id)
		var area: float = _area(room).get_area()
		var covered: float = 0.0
		for rect: Rect2 in _rects(room, Dressing.load_for(id)):
			covered += rect.get_area()
		(
			assert_float(covered / area)
			. override_failure_message("%s: %s of the floor" % [id, covered / area])
			. is_greater(0.25)
		)


func test_the_batch_c_rooms_are_furnished_to_about_a_third_of_the_floor() -> void:
	for id: StringName in [&"room_power_plant", &"room_capacitor_bank"]:
		var area: float = _area(_room(id)).get_area()
		var covered: float = 0.0
		for rect: Rect2 in _rects(_room(id), Dressing.load_for(id)):
			covered += rect.get_area()
		(
			assert_float(covered / area)
			. override_failure_message("%s: %s of the floor" % [id, covered / area])
			. is_between(0.25, 0.38)
		)


func test_the_batch_d_rooms_are_furnished_to_about_a_third_of_the_floor() -> void:
	for id: StringName in [&"room_security_post", &"room_artefact_vault", &"room_containment"]:
		var area: float = _area(_room(id)).get_area()
		var covered: float = 0.0
		for rect: Rect2 in _rects(_room(id), Dressing.load_for(id)):
			covered += rect.get_area()
		(
			assert_float(covered / area)
			. override_failure_message("%s: %s of the floor" % [id, covered / area])
			. is_between(0.25, 0.38)
		)


func test_held_artefacts_show_as_crates_up_to_the_rooms_slots() -> void:
	var def: RoomDef = _def(&"room_artefact_vault")
	var room: RoomState = _room(&"room_artefact_vault")
	room.id = &"room_7"
	var dressing: Dressing = Dressing.load_for(&"room_artefact_vault")
	var items := ArtefactsState.new()
	assert_int(DressingRules.held(items, room, def)).is_equal(0)
	for uid: int in 3:
		var record := ArtefactRecord.new()
		record.uid = uid
		record.room_uid = 7
		items.items.append(record)
	var other := ArtefactRecord.new()
	other.room_uid = 8
	items.items.append(other)
	assert_int(DressingRules.held(items, room, def)).is_equal(def.artefact_slots)
	for held: int in 3:
		var placed: Dictionary[StringName, Array] = DressingRules.place(room, def, dressing, held)
		var crates: Array = placed.get(PropGenVault.CRATE, [])
		assert_int(crates.size()).is_equal(mini(held, 2))
	var all: Dictionary[StringName, Array] = DressingRules.place(room, def, dressing)
	assert_int(all[PropGenVault.CRATE].size()).is_equal(2)


func test_the_node_draws_crates_for_housed_artefacts() -> void:
	var base := BaseState.new()
	base.grid_size = Vector2i(16, 12)
	base.levels.append(LevelState.new())
	var vault: RoomState = base.add_room(&"room_artefact_vault", 1, Vector2i(1, 1))
	vault.build_ticks_left = 0
	var node: BaseDressing3D = auto_free(BaseDressing3D.new())
	add_child(node)
	node.setup(base, _defs, 1)
	assert_int(node.count(PropGenVault.CRATE)).is_equal(0)
	var items := ArtefactsState.new()
	var record := ArtefactRecord.new()
	record.uid = 1
	record.room_uid = ArtefactRules.room_uid_of(vault.id)
	items.items.append(record)
	node.set_artefacts(items)
	assert_int(node.count(PropGenVault.CRATE)).is_equal(1)
	record.room_uid = ArtefactRecord.IN_HOLDING
	node.rebuild()
	assert_int(node.count(PropGenVault.CRATE)).is_equal(0)


func test_the_power_props_light_up_only_in_a_running_room() -> void:
	var base := BaseState.new()
	base.grid_size = Vector2i(12, 10)
	base.levels.append(LevelState.new())
	var plant: RoomState = base.add_room(&"room_power_plant", 1, Vector2i(1, 1))
	plant.build_ticks_left = 0
	plant.powered_on = false
	var node: BaseDressing3D = auto_free(BaseDressing3D.new())
	add_child(node)
	node.setup(base, _defs, 1)
	assert_int(node.count(PropGenPower.GENERATOR)).is_equal(8)
	assert_int(node.count(PropGenPower.GENERATOR_ON)).is_equal(0)
	plant.powered_on = true
	node.rebuild()
	assert_int(node.count(PropGenPower.GENERATOR)).is_equal(0)
	assert_int(node.count(PropGenPower.GENERATOR_ON)).is_equal(8)
	assert_int(node.count(PropGenPower.SWITCHBOARD)).is_equal(4)
	plant.damaged = true
	node.rebuild()
	assert_int(node.count(PropGenPower.GENERATOR_ON)).is_equal(0)
	assert_int(node.count(PropGenPower.GENERATOR)).is_equal(8)


func test_the_lit_variant_differs_from_the_dark_one() -> void:
	var dark: Mesh = _kit.mesh(PropGenPower.CAPACITORS)
	var lit: Mesh = _kit.mesh(PropGenPower.CAPACITORS_ON)
	var emits: int = 0
	for mesh: Mesh in [dark, lit]:
		for i: int in mesh.get_surface_count():
			var mat: StandardMaterial3D = mesh.surface_get_material(i)
			emits += int(mat.emission_enabled) * (1 if mesh == lit else 100)
	assert_int(emits).is_equal(1)
	assert_vector(lit.get_aabb().size).is_equal_approx(dark.get_aabb().size, Vector3.ONE * 0.001)


func test_every_dressing_file_is_well_formed() -> void:
	for id: StringName in Dressing.ids():
		var dressing: Dressing = Dressing.load_for(id)
		assert_array(dressing.errors).is_empty()
		assert_object(_def(id)).is_not_null()
		assert_str(String(dressing.room_def)).is_equal(String(id))
		assert_int(dressing.props.size()).is_greater(0)
		for prop: Dressing.Prop in dressing.props:
			(
				assert_bool(_kit.has(prop.piece))
				. override_failure_message("%s: unknown piece %s" % [id, prop.piece])
				. is_true()
			)
			assert_object(_kit.mesh(prop.piece)).is_not_null()


func test_work_spots_equal_staff_slots() -> void:
	for id: StringName in Dressing.ids():
		var dressing: Dressing = Dressing.load_for(id)
		(
			assert_int(dressing.spots.size())
			. override_failure_message("%s: spots vs slots" % id)
			. is_equal(_def(id).staff_slots)
		)


func test_props_stay_inside_the_footprint_for_every_rotation() -> void:
	for id: StringName in Dressing.ids():
		var dressing: Dressing = Dressing.load_for(id)
		for rotated: bool in [false, true] if _def(id).rotatable else [false]:
			var room: RoomState = _room(id, rotated)
			var inside: Rect2 = _area(room).grow(-WALL_CLEAR)
			for rect: Rect2 in _rects(room, dressing):
				(
					assert_bool(inside.encloses(rect))
					. override_failure_message(
						"%s rotated=%s: %s outside %s" % [id, rotated, rect, inside]
					)
					. is_true()
				)


func test_work_spots_are_inside_the_room_and_not_inside_props() -> void:
	for id: StringName in Dressing.ids():
		var dressing: Dressing = Dressing.load_for(id)
		for rotated: bool in [false, true] if _def(id).rotatable else [false]:
			var room: RoomState = _room(id, rotated)
			_check_spots(room, dressing)


func _check_spots(room: RoomState, dressing: Dressing) -> void:
	var inside: Rect2 = _area(room).grow(-WALL_CLEAR)
	var solid: Array[Rect2] = []
	var placed: Dictionary[StringName, Array] = DressingRules.place(
		room, _def(room.def_id), dressing
	)
	for piece: StringName in placed:
		if SEATS.has(piece):
			continue
		for xf: Transform3D in placed[piece]:
			solid.append(DressingRules.floor_rect(xf, _kit.bounds(piece)))
	for spot: Dictionary in DressingRules.spots(room, _def(room.def_id), dressing):
		var at: Vector3 = spot["position"]
		var point := Vector2(at.x, at.z)
		assert_bool(inside.has_point(point)).is_true()
		for rect: Rect2 in solid:
			(
				assert_bool(rect.has_point(point))
				. override_failure_message(
					"%s: spot %s inside prop %s" % [room.def_id, point, rect]
				)
				. is_false()
			)


func test_a_rotated_room_turns_its_props_a_quarter_clockwise() -> void:
	var def: RoomDef = _def(&"room_workshop")
	var plain: RoomState = _room(&"room_workshop")
	var turned: RoomState = _room(&"room_workshop", true)
	# The footprint's top-left cell, 0.5 m east of its centre, goes to the top-right cell, 0.5 m
	# south of its centre.
	var before: Vector3 = DressingRules.to_world(plain, def, Vector2i(0, 0), Vector2(0.5, 0.0))
	var after: Vector3 = DressingRules.to_world(turned, def, Vector2i(0, 0), Vector2(0.5, 0.0))
	var corner: Vector3 = DressingRules.corner(plain)
	assert_vector(before - corner).is_equal_approx(Vector3(2.0, 0.0, 1.5), Vector3.ONE * 0.001)
	assert_vector(after - corner).is_equal_approx(
		Vector3(def.size_cells.y * 3.0 - 1.5, 0.0, 2.0), Vector3.ONE * 0.001
	)
	assert_float(DressingRules.world_yaw(turned, 0.0)).is_equal_approx(-PI * 0.5, 0.001)
	assert_float(DressingRules.world_yaw(plain, 1.0)).is_equal(1.0)


func test_only_built_rooms_are_dressed() -> void:
	var dressing: Dressing = Dressing.load_for(&"room_workshop")
	var site: RoomState = _room(&"room_workshop", false, false)
	var def: RoomDef = _def(&"room_workshop")
	assert_int(DressingRules.place(site, def, dressing).size()).is_equal(0)
	assert_int(DressingRules.spots(site, def, dressing).size()).is_equal(0)
	assert_int(DressingRules.place(_room(&"room_workshop"), def, dressing).size()).is_greater(0)


func test_a_room_without_dressing_is_left_bare() -> void:
	assert_object(Dressing.load_for(&"room_corridor")).is_null()
	var room: RoomState = _room(&"room_corridor")
	assert_int(DressingRules.place(room, _def(&"room_corridor"), null).size()).is_equal(0)


func test_the_node_draws_built_rooms_one_multimesh_per_piece() -> void:
	var base := BaseState.new()
	base.grid_size = Vector2i(12, 10)
	base.levels.append(LevelState.new())
	var done: RoomState = base.add_room(&"room_workshop", 1, Vector2i(1, 1))
	base.add_room(&"room_research_lab", 1, Vector2i(7, 1)).build_ticks_left = 4
	var node: BaseDressing3D = auto_free(BaseDressing3D.new())
	add_child(node)
	node.setup(base, _defs, 1)
	var dressing: Dressing = Dressing.load_for(&"room_workshop")
	var expected: Dictionary[StringName, int] = {}
	for prop: Dressing.Prop in dressing.props:
		expected[prop.piece] = expected.get(prop.piece, 0) + 1
	for piece: StringName in expected:
		assert_int(node.count(piece)).is_equal(expected[piece])
	assert_int(node.count(&"prop_shelves_thintall")).is_equal(
		expected.get(&"prop_shelves_thintall", 0)
	)
	assert_int(node.work_spots(done).size()).is_equal(2)
	assert_int(node.draw_calls()).is_greater(0)
	node.show_level(2)
	assert_int(node.draw_calls()).is_equal(0)


func test_the_gate_stands_on_a_ramp_inside_its_room() -> void:
	var dressing: Dressing = Dressing.load_for(&"room_gate")
	var pieces: Array[StringName] = []
	for prop: Dressing.Prop in dressing.props:
		pieces.append(prop.piece)
	assert_bool(pieces.has(PropGen.RING)).is_true()
	assert_bool(pieces.has(PropGen.RAMP)).is_true()
