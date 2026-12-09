## Blast door upgrades of room doors (M16-03): the commands, building, sealing, breaching,
## plating, and the doors that go with halls coming and going.
## Bible: docs/content/base-3d.md section 5
extends GdUnitTestSuite


func _quarters(game: GameState) -> RoomState:
	for room: RoomState in game.base.rooms:
		if room.def_id == &"room_quarters":
			return room
	return null


func _game() -> GameState:
	var game := ConstructionFixture.grown()
	game.flags[ResearchPerks.BLAST_DOOR] = true
	return game


func _built_blast(game: GameState) -> RoomDoorState:
	var room: RoomState = _quarters(game)
	var door: RoomDoorState = room.doors[0]
	var upgraded := ConstructionFixture.run(
		game, UpgradeRoomDoorCommand.create(room.id, door.cell, door.side)
	)
	assert_bool(upgraded.is_ok).is_true()
	var system := ConstructionSystem.new()
	for _tick: int in game.balance.door_build_ticks + 2:
		system.tick(game)
	return door


func test_upgrade_pays_and_builds_over_ticks() -> void:
	var game := _game()
	var room: RoomState = _quarters(game)
	var door: RoomDoorState = room.doors[0]
	var funds: int = game.budget.funds_k
	var result := ConstructionFixture.run(
		game, UpgradeRoomDoorCommand.create(room.id, door.cell, door.side)
	)
	assert_bool(result.is_ok).is_true()
	assert_int(game.budget.funds_k).is_equal(funds - game.balance.door_cost_k)
	assert_int(door.kind).is_equal(RoomDoorState.Kind.BLAST)
	assert_int(door.build_ticks_left).is_equal(game.balance.door_build_ticks)
	assert_bool(RoomBlast.any_building(game.base)).is_true()
	var system := ConstructionSystem.new()
	for _tick: int in game.balance.door_build_ticks + 2:
		system.tick(game)
	assert_int(door.build_ticks_left).is_equal(0)
	assert_bool(RoomBlast.is_built_blast(door)).is_true()


func test_upgrade_refusals() -> void:
	var game := _game()
	var room: RoomState = _quarters(game)
	var door: RoomDoorState = room.doors[0]
	var gate: RoomState = null
	for candidate: RoomState in game.base.rooms:
		if candidate.def_id == StartingBase.GATE_ROOM_DEF:
			gate = candidate
	var gate_door: RoomDoorState = gate.doors[0]
	var refused: CommandResult = (
		UpgradeRoomDoorCommand.create(gate.id, gate_door.cell, gate_door.side).validate(game)
	)
	assert_str(refused.error_code).is_equal("gate_room")
	refused = UpgradeRoomDoorCommand.create(room.id, Vector2i(0, 0), 0).validate(game)
	assert_str(refused.error_code).is_equal("no_door")
	game.budget.funds_k = 0
	refused = UpgradeRoomDoorCommand.create(room.id, door.cell, door.side).validate(game)
	assert_str(refused.error_code).is_equal("insufficient_funds")
	game.budget.funds_k = 1000
	game.flags[ResearchPerks.BLAST_DOOR] = false
	refused = UpgradeRoomDoorCommand.create(room.id, door.cell, door.side).validate(game)
	assert_str(refused.error_code).is_equal("needs_research")


func test_seal_blocks_the_path_and_open_frees_it() -> void:
	var game := _game()
	var room: RoomState = _quarters(game)
	var door: RoomDoorState = _built_blast(game)
	var inside := Vector3i(door.cell.x, door.cell.y, 2)
	var far := Vector3i(20, 15, 2)
	var sealed := ConstructionFixture.run(
		game, SetRoomDoorCommand.create(room.id, door.cell, door.side, RoomDoorState.Mode.SEALED)
	)
	assert_bool(sealed.is_ok).is_true()
	assert_int(BasePaths.find(game.base, inside, far, game.room_defs).size()).is_equal(0)
	var edge: Vector4i = BasePaths.first_sealed_edge(game.base, inside, far, game.room_defs)
	assert_object(edge).is_equal(Vector4i(door.cell.x, door.cell.y, 2, door.side))
	var entered: Vector3i = BasePaths.first_sealed_door(game.base, inside, far, game.room_defs)
	assert_int(entered.x).is_equal(door.outside().x)
	var opened := ConstructionFixture.run(
		game, SetRoomDoorCommand.create(room.id, door.cell, door.side, RoomDoorState.Mode.OPEN)
	)
	assert_bool(opened.is_ok).is_true()
	assert_int(BasePaths.find(game.base, inside, far, game.room_defs).size()).is_greater(0)


func test_set_refuses_a_plain_or_unbuilt_door() -> void:
	var game := _game()
	var room: RoomState = _quarters(game)
	var door: RoomDoorState = room.doors[0]
	var set_sealed := SetRoomDoorCommand.create(
		room.id, door.cell, door.side, RoomDoorState.Mode.SEALED
	)
	assert_str(set_sealed.validate(game).error_code).is_equal("not_blast")
	ConstructionFixture.run(game, UpgradeRoomDoorCommand.create(room.id, door.cell, door.side))
	assert_str(set_sealed.validate(game).error_code).is_equal("not_built")


func test_breaching_returns_the_door_to_plain() -> void:
	var game := _game()
	var room: RoomState = _quarters(game)
	var door: RoomDoorState = _built_blast(game)
	door.mode = RoomDoorState.Mode.SEALED
	var edge := Vector4i(door.cell.x, door.cell.y, 2, door.side)
	for _tick: int in 14:
		RoomBlast.breach_step(game, edge, 15)
	assert_bool(door.blocks()).is_true()
	RoomBlast.breach_step(game, edge, 15)
	assert_int(door.kind).is_equal(RoomDoorState.Kind.PLAIN)
	assert_int(door.mode).is_equal(RoomDoorState.Mode.OPEN)
	assert_bool(room.doors.has(door)).is_true()


func test_plating_doubles_the_breach_time() -> void:
	var game := _game()
	var door: RoomDoorState = _built_blast(game)
	door.mode = RoomDoorState.Mode.SEALED
	var plating := InstallationState.new()
	plating.def = SentryRules.PLATING
	door.installations.append(plating)
	var edge := Vector4i(door.cell.x, door.cell.y, 2, door.side)
	for _tick: int in 29:
		RoomBlast.breach_step(game, edge, 15)
	assert_bool(door.blocks()).is_true()
	RoomBlast.breach_step(game, edge, 15)
	assert_bool(door.blocks()).is_false()
	assert_bool(door.installations.is_empty()).is_true()


func test_plating_fits_a_built_blast_door_only() -> void:
	var game := _game()
	var room: RoomState = _quarters(game)
	var door: RoomDoorState = room.doors[0]
	var def: InstallationDef = load("res://data/installations/installation_door_plating.tres")
	game.installation_defs[def.id] = def
	game.research.done.append(def.requires_research)
	var fit := InstallCommand.create_room_door(room.id, door.cell, door.side, def.id)
	assert_str(fit.validate(game).error_code).is_equal("wrong_host")
	_built_blast(game)
	var result := ConstructionFixture.run(game, fit)
	assert_bool(result.is_ok).is_true()
	assert_int(door.installations.size()).is_equal(1)
	var system := ConstructionSystem.new()
	for _tick: int in def.build_ticks + 2:
		system.tick(game)
	assert_bool(RoomBlast.plated(door)).is_true()
	var again: CommandResult = fit.validate(game)
	assert_str(again.error_code).is_equal("host_full")


func test_command_dicts_round_trip() -> void:
	var up := UpgradeRoomDoorCommand.create(&"room_3", Vector2i(4, 5), 2)
	var back: Result = UpgradeRoomDoorCommand.from_dict(up.to_dict())
	assert_bool(back.is_ok).is_true()
	var rebuilt: Command = back.value
	assert_dict(rebuilt.to_dict()).is_equal(up.to_dict())
	var seal := SetRoomDoorCommand.create(&"room_3", Vector2i(4, 5), 1, RoomDoorState.Mode.SEALED)
	var set_back: Result = SetRoomDoorCommand.from_dict(seal.to_dict())
	assert_bool(set_back.is_ok).is_true()
	var seal_rebuilt: Command = set_back.value
	assert_dict(seal_rebuilt.to_dict()).is_equal(seal.to_dict())
	assert_bool(CommandFactory.registered_types().has(&"set_room_door")).is_true()


func test_dead_doors_go_when_a_hall_is_cancelled() -> void:
	var game := _game()
	var room: RoomState = game.base.add_room(&"room_research_lab", 2, Vector2i(20, 12))
	RoomDoors.post_assigned(game, RoomDoors.assign_placed(game.base, game.room_defs, [room]))
	assert_int(room.doors.size()).is_equal(1)
	assert_bool(RoomDoors.rooms_without_way_in(game.base).has(room)).is_false()
	for hall: RoomState in game.base.rooms.duplicate():
		if hall.def_id == StartingBase.CORRIDOR_DEF and hall.level == 2:
			if hall.origin.x in range(18, 26):
				game.base.remove_room(hall.id)
	RoomDoors.drop_dead(game)
	assert_int(room.doors.size()).is_equal(0)
	assert_bool(RoomDoors.rooms_without_way_in(game.base).has(room)).is_true()


func test_no_way_in_alert_clears_with_the_state() -> void:
	var game := _game()
	var room: RoomState = _quarters(game)
	var kept: Array[RoomDoorState] = room.doors.duplicate()
	room.doors.clear()
	var kinds: Array[StringName] = []
	for entry: AlertEntry in AlertRules.current(game):
		kinds.append(entry.kind)
	assert_bool(kinds.has(&"no_way_in")).is_true()
	room.doors.assign(kept)
	kinds.clear()
	for entry: AlertEntry in AlertRules.current(game):
		kinds.append(entry.kind)
	assert_bool(kinds.has(&"no_way_in")).is_false()


func test_a_new_lift_segment_gives_a_door_to_a_room_beside_it() -> void:
	var game := _game()
	game.base.levels.append(LevelState.new())
	var room: RoomState = game.base.add_room(&"room_research_lab", 4, Vector2i(34, 14))
	assert_int(room.doors.size()).is_equal(0)
	LiftShafts.extend(game, 4)
	assert_int(room.doors.size()).is_equal(1)
