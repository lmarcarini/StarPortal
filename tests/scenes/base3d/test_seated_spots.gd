extends GdUnitTestSuite
## Seated work spots and the seated poses (owner request 2026-12-12: people sitting at work and
## resting): a spot marked "seated" reads as seated, every seated spot stands on a chair and every
## spot on a chair is seated, the spot list says so, and the people placed on seated spots work
## sitting.
## Design: docs/content/base-3d.md section 4; docs/content/portraits.md

var _kit: PropKit = PropKit.new()


func _def(id: StringName) -> RoomDef:
	for def: DefBase in Registry.get_all_of(RoomDef):
		if def.id == id:
			return def as RoomDef
	return null


func _room(id: StringName) -> RoomState:
	var room := RoomState.new()
	room.id = &"room_t"
	room.def_id = id
	room.level = 1
	room.origin = Vector2i(3, 2)
	return room


func test_a_spot_marked_seated_reads_as_seated() -> void:
	var data: Dictionary = {
		"room": "room_t",
		"spots": [{"cell": [0, 0], "seated": true}, {"cell": [1, 0]}],
	}
	var dressing: Dressing = Dressing.from_dict(data)
	assert_bool(dressing.spots[0].seated).is_true()
	assert_bool(dressing.spots[1].seated).is_false()


func test_seated_spots_are_exactly_the_spots_on_chairs() -> void:
	for id: StringName in Dressing.ids():
		var room: RoomState = _room(id)
		var def: RoomDef = _def(id)
		var dressing: Dressing = Dressing.load_for(id)
		var placed: Dictionary[StringName, Array] = DressingRules.place(room, def, dressing)
		var chairs: Array[Rect2] = []
		for xf: Transform3D in placed.get(&"prop_chair", []):
			chairs.append(DressingRules.floor_rect(xf, _kit.bounds(&"prop_chair")))
		for spot: Dictionary in DressingRules.spots(room, def, dressing):
			var at: Vector3 = spot["position"]
			var on_chair: bool = chairs.any(
				func(rect: Rect2) -> bool: return rect.has_point(Vector2(at.x, at.z))
			)
			(
				assert_bool(spot["seated"])
				. override_failure_message("%s: spot %s on a chair: %s" % [id, at, on_chair])
				. is_equal(on_chair)
			)


func test_the_desk_rooms_have_seated_spots() -> void:
	for id: StringName in [
		&"room_control", &"room_personnel_office", &"room_research_lab", &"room_infirmary"
	]:
		var spots: Array[Dictionary] = DressingRules.spots(
			_room(id), _def(id), Dressing.load_for(id)
		)
		assert_bool(spots.is_empty()).is_false()
		for spot: Dictionary in spots:
			assert_bool(spot["seated"]).is_true()


func test_the_seated_poses_are_in_the_table() -> void:
	for pose: String in [PeopleSpots.SIT_WORK, PeopleSpots.REST, "sit"]:
		assert_int(BodyFrames.frame_count(pose)).is_greater(0)
	assert_str(BodyFrames.frame(PeopleSpots.SIT_WORK, 0)["legs"]).is_equal("chair")
	assert_str(BodyFrames.frame(PeopleSpots.REST, 0)["legs"]).is_equal("floor")


func test_seated_people_sit_at_one_height_whatever_their_height() -> void:
	var record: Dictionary = AppearanceRules.roll_seeded("seat", "science")
	var tall: Dictionary = record.merged({"height": AppearanceRules.HEIGHT_MAX}, true)
	var short: Dictionary = record.merged({"height": AppearanceRules.HEIGHT_MIN}, true)
	for pose: String in [PeopleSpots.SIT_WORK, PeopleSpots.REST]:
		var a := BodyPainter.new(tall, "front", BodyFrames.frame(pose, 0))
		var b := BodyPainter.new(short, "front", BodyFrames.frame(pose, 0))
		assert_int(a.up).is_equal(b.up)
	var standing := BodyPainter.new(tall, "front", BodyFrames.frame("idle", 0))
	var seated := BodyPainter.new(tall, "front", BodyFrames.frame(PeopleSpots.SIT_WORK, 0))
	assert_int(seated.up).is_greater(standing.up)
