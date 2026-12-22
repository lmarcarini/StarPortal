## Tests for the artefacts in the base's 3D cut-away: they stand on hover pallets where the state
## has them and glide through the base's doors and levels when they are moved.
## Bible: docs/content/m4-core-systems.md section 5 (The hover pallet)
extends GdUnitTestSuite

var _state: GameState = null
var _vault: RoomState = null
var _node: BaseArtefacts3D = null


func before_test() -> void:
	_state = ConstructionFixture.state()
	PowerFixture.load_room_defs(_state)
	_state.artefact_defs[&"spine"] = Registry.get_def(&"spine")
	_state.artefact_defs[&"kindred_loom"] = Registry.get_def(&"kindred_loom")
	_vault = _state.base.add_room(&"room_artefact_vault", 2, Vector2i(2, 2))
	_vault.build_ticks_left = 0
	RoomState.revision += 1
	_node = auto_free(BaseArtefacts3D.new())
	add_child(_node)


func _run(seconds: float, seen: bool = true) -> void:
	for step: int in ceili(seconds / 0.1):
		_node.advance(_state, 0.1, seen)


func _spot(place: Vector2i) -> Vector3:
	return BaseArtefacts3D.spot_of(_state, place).at


func test_it_stands_in_the_gate_room() -> void:
	var uid: int = StoryRulesItems.give_artefact(_state, &"spine")
	_run(0.1)
	var pallet: HoverPallet = _node.trip_of(uid).pallet
	assert_vector(pallet.position).is_equal(_spot(Vector2i(ArtefactRecord.IN_HOLDING, 0)))
	assert_bool(pallet.visible).is_true()
	_node.show_level(2)
	assert_bool(pallet.visible).is_false()


func test_with_no_way_to_the_room_it_is_just_there() -> void:
	var uid: int = StoryRulesItems.give_artefact(_state, &"spine")
	_run(0.1)
	var vault_uid: int = ArtefactRules.room_uid_of(_vault.id)
	ArtefactRules.move(_state, uid, vault_uid)
	_run(0.1)
	assert_vector(_node.trip_of(uid).pallet.position).is_equal(_spot(Vector2i(vault_uid, 0)))
	assert_int(_node.level_of(uid)).is_equal(2)


func test_one_waiting_at_the_gate_glides_to_the_free_spot() -> void:
	var first: int = StoryRulesItems.give_artefact(_state, &"spine")
	StoryRulesItems.give_artefact(_state, &"kindred_loom")
	var third: int = StoryRulesItems.give_artefact(_state, &"spine")
	_run(0.1)
	ArtefactRules.lose(_state, first)
	ArtefactRules.move(_state, third, ArtefactRecord.IN_HOLDING)
	_run(3.0, false)
	var pallet: HoverPallet = _node.trip_of(third).pallet
	assert_vector(pallet.position).is_equal(_spot(Vector2i(ArtefactRecord.AT_GATE, 0)))
	_run(3.0)
	assert_float(pallet.lift()).is_equal(1.0)
	_run(20.0)
	assert_vector(pallet.position).is_equal(_spot(Vector2i(ArtefactRecord.IN_HOLDING, 0)))
	assert_float(pallet.lift()).is_equal(0.0)
	assert_object(_node.trip_of(first)).is_null()


func test_one_without_a_model_becomes_a_crate_on_the_shelf() -> void:
	var uid: int = StoryRulesItems.give_artefact(_state, &"kindred_loom")
	_run(0.1)
	assert_int(_node.crates(_state).items.size()).is_equal(0)
	ArtefactRules.move(_state, uid, ArtefactRules.room_uid_of(_vault.id))
	_run(0.2)
	assert_object(_node.trip_of(uid)).is_null()
	assert_int(_node.crates(_state).items.size()).is_equal(1)


func test_it_takes_the_lift_to_another_level() -> void:
	var base: BaseState = _state.base
	base.rooms.clear()
	base.doors.clear()
	base.add_room(&"room_gate", 1, Vector2i(0, 0))
	for x: int in 9:
		base.add_room(&"room_corridor", 1, Vector2i(x, 8))
	base.add_room(&"room_lift", 1, Vector2i(9, 8))
	base.add_room(&"room_lift", 2, Vector2i(9, 8))
	base.add_room(&"room_corridor", 2, Vector2i(8, 8))
	var vault: RoomState = base.add_room(&"room_artefact_vault", 2, Vector2i(5, 5))
	for room: RoomState in base.rooms:
		room.build_ticks_left = 0
	RoomDoors.assign_placed(base, _state.room_defs, base.rooms)
	var uid: int = StoryRulesItems.give_artefact(_state, &"spine")
	_run(0.1)
	var vault_uid: int = ArtefactRules.room_uid_of(vault.id)
	ArtefactRules.move(_state, uid, vault_uid)
	_run(4.0)
	assert_int(_node.level_of(uid)).is_equal(1)
	assert_bool(_node.trip_of(uid).pallet.visible).is_true()
	_run(25.0)
	assert_int(_node.level_of(uid)).is_equal(2)
	assert_vector(_node.trip_of(uid).pallet.position).is_equal(_spot(Vector2i(vault_uid, 0)))
	assert_bool(_node.trip_of(uid).pallet.visible).is_false()
