class_name MissionSheetPlaces
extends RefCounted
## The team's places on the mission sheet (M9-05): the leader's big place and the others' small
## ones, each a face tile that takes the person off when tapped. Split from MissionSheet.
## Bible: docs/content/m9-expeditions-first.md section 5


## Fills [param places] with one face tile per place of the team of [param draft]; tapping a
## filled one calls [param on_tap] with the person id.
static func fill(
	places: Control, state: GameState, draft: ExpeditionPlanDraft, on_tap: Callable
) -> void:
	for child: Node in places.get_children():
		places.remove_child(child)
		child.queue_free()
	var count: int = OfficePerks.team_size(state)
	var others: int = count - 1
	var area: Rect2 = MissionSheet.OTHERS_RECT
	var side: float = minf(area.size.y, (area.size.x - (others - 1) * 8.0) / others)
	for i: int in count:
		var rect: Rect2 = MissionSheet.LEADER_RECT
		if i > 0:
			rect = Rect2(area.position + Vector2((i - 1) * (side + 8.0), 0), Vector2.ONE * side)
		var person_id: StringName = draft.people[i] if i < draft.people.size() else &""
		var tile: FaceTile = face(state, "Face_%d" % i, rect.size, person_id)
		tile.position = rect.position
		places.add_child(tile)
		if not person_id.is_empty():
			tile.pressed.connect(on_tap.bind(person_id))


## A face tile named [param node_name] of size [param side] showing [param person_id].
static func face(
	state: GameState, node_name: String, side: Vector2, person_id: StringName
) -> FaceTile:
	var tile: FaceTile = FaceTile.new()
	tile.name = node_name
	tile.custom_minimum_size = side
	tile.size = side
	tile.show_person(state.staff.find_person(person_id))
	if not person_id.is_empty():
		tile.set_meta(&"person_id", String(person_id))
	return tile


## Fills [param flow] with a face per free person of [param state] (dimmed when [param draft]
## has them; a press calls [param on_press][0], pick, or [param on_press][1], make leader, with
## the id), then a dimmed face per person who works in a room (owner playtest 2026-12-17).
static func fill_free(
	flow: Control, state: GameState, draft: ExpeditionPlanDraft, on_press: Array[Callable]
) -> void:
	var side := Vector2.ONE * MissionSheet.FREE_FACE
	for person: PersonState in ExpeditionRules.free_people(state):
		var tile: FaceTile = face(state, "Free_" + String(person.id), side, person.id)
		var picked: bool = person.id in draft.people
		tile.modulate = Color(1, 1, 1, 0.45) if picked else Color.WHITE
		tile.pressed.connect(on_press[1 if picked else 0].bind(person.id))
		flow.add_child(tile)
	for person: PersonState in room_bound(state):
		flow.add_child(room_face(state, person, side))


## The people on base who could go but work in a room (ExpeditionRules.WORKS_IN_ROOM), in
## roster order.
static func room_bound(state: GameState) -> Array[PersonState]:
	var found: Array[PersonState] = []
	for person: PersonState in state.staff.people:
		if ExpeditionRules.person_error(state, person.id) == ExpeditionRules.WORKS_IN_ROOM:
			found.append(person)
	return found


## A dimmed face of [param person], who works in a room, of size [param side]: a base badge,
## the room on the hover card, and no press.
static func room_face(state: GameState, person: PersonState, side: Vector2) -> FaceTile:
	var tile: FaceTile = face(state, "Busy_" + String(person.id), side, person.id)
	var room: String = PersonnelText.room_name(state, state.base.find_room(person.room_id))
	var line: String = TranslationServer.translate(&"STATION_WORKS_IN_ROOM")
	tile.show_room_work(line.format({"room": room}))
	tile.modulate = Color(1, 1, 1, 0.5)
	tile.focus_mode = Control.FOCUS_NONE
	return tile
