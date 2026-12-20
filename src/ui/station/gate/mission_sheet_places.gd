class_name MissionSheetPlaces
extends RefCounted
## The team's places on the mission sheet (M9-05; M18-06): the leader's big place and the others'
## small ones, each a face tile that opens the person picker when pressed and swaps with another
## place when dragged onto it. Split from MissionSheet.
## Bible: docs/content/m9-expeditions-first.md section 5; m18-simple-record.md section 6


## Fills [param places] with one face tile per place of the team of [param draft], empty ones
## included (M18-06): pressing one calls [param on_place][0] with its index (the person picker);
## dragging a face onto another place calls [param on_place][1] with both indexes (a swap).
static func fill(
	places: Control, state: GameState, draft: ExpeditionPlanDraft, on_place: Array[Callable]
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
		tile.set_meta(&"slot", i)
		places.add_child(tile)
		tile.pressed.connect(on_place[0].bind(i))
		_forward_drag(tile, i, on_place[1])


## Lets [param tile] (place [param index]) be dragged onto another place, calling [param on_swap].
static func _forward_drag(tile: FaceTile, index: int, on_swap: Callable) -> void:
	tile.set_drag_forwarding(
		func(_at: Vector2) -> Variant:
			if not tile.has_meta(&"person_id"):
				return null
			var preview: FaceTile = face_copy(tile)
			tile.set_drag_preview(preview)
			return {"slot": index},
		func(_at: Vector2, data: Variant) -> bool: return _slot_of(data) >= 0,
		func(_at: Vector2, data: Variant) -> void: on_swap.call(_slot_of(data), index)
	)


## The place a drag of a face carries in [param data]; -1 for anything else.
static func _slot_of(data: Variant) -> int:
	if not data is Dictionary:
		return -1
	var drag: Dictionary = data
	var slot: int = drag.get("slot", -1)
	return slot


## A small copy of [param tile]'s face for the drag preview.
static func face_copy(tile: FaceTile) -> FaceTile:
	var preview := FaceTile.new()
	preview.custom_minimum_size = tile.size * 0.8
	preview.size = tile.size * 0.8
	preview.show_person(tile.get_person())
	preview.modulate = Color(1, 1, 1, 0.8)
	return preview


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


## The people on base who could go but work in a room (ExpeditionRules.WORKS_IN_ROOM), in
## roster order.
static func room_bound(state: GameState) -> Array[PersonState]:
	var found: Array[PersonState] = []
	for person: PersonState in state.staff.people:
		if ExpeditionRules.person_error(state, person.id) == ExpeditionRules.WORKS_IN_ROOM:
			found.append(person)
	return found
