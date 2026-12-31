## Tests for the other peoples in 3D: every member the game can roll is put together from pieces
## that exist at every level of detail, stands and walks, keeps the drawing's colours, and is
## shown wherever the staff's figures are.
## Bible: docs/content/portraits.md ("Other peoples")
extends GdUnitTestSuite

const LEVELS: Array[String] = [PersonLook.NEAR, PersonLook.HALL, PersonLook.FAR]
## What is too small for the model for a long way off.
const TOO_SMALL: Array[String] = ["skin_whiskers", "gold_fin_0", "gold_fin_1", "gold_fin_2"]
const SCULPTED: Array[String] = ["ushen", "oru", "ossar"]


## A few members of [param people] in every role.
func _members(people: String, count: int = 6) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for role: String in AlienLook.ROLES[people]:
		for index: int in count:
			out.append(AlienLook.roll(people, role, "member %d" % index))
	return out


func _body(record: Dictionary, detail: String) -> StaffBody3D:
	var body: StaffBody3D = auto_free(StaffBody3D.new())
	body.detail = detail
	add_child(body)
	body.show_record(record)
	return body


func _triangles(mesh: ArrayMesh) -> int:
	var corners: int = 0
	for surface: int in mesh.get_surface_count():
		corners += mesh.surface_get_array_index_len(surface)
	return corners / 3


func test_every_people_has_a_figure() -> void:
	for people: String in AlienLook.ROLES:
		for record: Dictionary in _members(people, 1):
			assert_bool(PeopleStyle.has_figure(record)).is_true()


func test_the_sculpted_peoples_have_their_pieces_at_every_level() -> void:
	for people: String in SCULPTED:
		for detail: String in LEVELS:
			var record: Dictionary = AlienLook.roll(people, "", "a")
			var kept: PersonPieces = PersonPieces.of(AlienFigure.model_path(record, detail))
			for member: Dictionary in _members(people, 12):
				assert_array(_missing(AlienFigure.pieces(member), kept, detail)).is_empty()


func _missing(groups: Dictionary, kept: PersonPieces, detail: String) -> Array[String]:
	var out: Array[String] = []
	for group: Array in groups.values():
		for piece: String in group:
			if detail == PersonLook.FAR and piece in TOO_SMALL:
				continue
			if not kept.by_name.has(piece):
				out.append(piece)
	return out


func test_the_kindred_have_their_clothes_at_every_level() -> void:
	for detail: String in LEVELS:
		for member: Dictionary in _members("kindred"):
			var kept: PersonPieces = PersonPieces.of(KindredFigure.model_path(member, detail))
			assert_array(_missing(KindredFigure.pieces(member, detail), kept, detail)).is_empty()


func test_everybody_stands_and_walks() -> void:
	for people: String in AlienLook.ROLES:
		for record: Dictionary in _members(people, 1):
			var body: StaffBody3D = _body(record, PersonLook.HALL)
			var player := body.find_children("*", "AnimationPlayer", true, false)[0]
			for pose: String in ["walk", "idle"]:
				body.play(pose)
				assert_bool((player as AnimationPlayer).is_playing()).is_true()


func test_who_holds_a_lamp_keeps_it_up() -> void:
	var bearer: Dictionary = AlienLook.roll("ushen", "lampbearer", "a")
	var tender: Dictionary = AlienLook.roll("ushen", "tender", "a")
	assert_str(String(AlienFigure.movement(bearer, &"walk"))).is_equal("walk_held")
	assert_str(String(AlienFigure.movement(tender, &"walk"))).is_equal("walk")


func test_the_figures_are_light_enough() -> void:
	for people: String in AlienLook.ROLES:
		for record: Dictionary in _members(people, 2):
			var hall: ArrayMesh = _body(record, PersonLook.HALL).get_mesh()
			var far: ArrayMesh = _body(record, PersonLook.FAR).get_mesh()
			assert_int(_triangles(hall)).override_failure_message(str(record)).is_less(17000)
			assert_int(_triangles(far)).override_failure_message(str(record)).is_less(5000)


func test_roles_do_not_look_alike() -> void:
	for people: String in SCULPTED:
		var seen: Array[Dictionary] = []
		for role: String in AlienLook.ROLES[people]:
			var pieces: Dictionary = AlienFigure.pieces(AlienLook.roll(people, role, "a"))
			assert_array(seen).not_contains([pieces])
			seen.append(pieces)


func test_the_shawl_has_the_colours_of_the_drawing() -> void:
	var record: Dictionary = AlienLook.roll("kindred", "weaver", "a")
	var kind: int = KindredGarb.kind_of(record)
	var made: ShaderMaterial = AlienInks.material("weave", record, PersonLook.NEAR)
	assert_that(made.get_shader_parameter(&"ink")).is_equal(Color.html(KindredGarb.SHAWLS[kind]))


func test_a_kindred_keeps_the_staffs_face() -> void:
	var record: Dictionary = AlienLook.roll("kindred", "elder", "a")
	var surfaces: Dictionary[String, PersonMesh.Joined] = PersonMesh.shape(
		record,
		PersonPieces.of(PersonLook.model_path(record, PersonLook.NEAR)).by_name.merged(
			PersonPieces.of(KindredFigure.model_path(record, PersonLook.NEAR)).by_name
		),
		PersonLook.NEAR
	)
	assert_array(surfaces.keys()).contains(["skin", "eyes", "hair", "cloth", "weave", "wool"])


func test_every_grain_is_there() -> void:
	assert_array(AlienInks.grain_paths()).is_not_empty()
	for path: String in AlienInks.grain_paths():
		assert_bool(ResourceLoader.exists(path)).is_true()
