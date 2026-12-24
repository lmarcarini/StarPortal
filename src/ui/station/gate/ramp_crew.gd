class_name RampCrew
extends RefCounted
## Pure rules for [TeamOnRamp]: who stands at the Gate hall's posts, and distances along a
## walk path. No nodes.
## Bible: docs/content/interface-reference.md section 7

## The post at the drone station (DroneStation3D).
const STATION_POST: StringName = &"post_drone_station"
## Post marker to the role that stands there, and the pose and facing used.
const POSTS: Dictionary[StringName, Array] = {
	STATION_POST: [&"role_scientist", "work", "back"],
	&"post_blast_door": [&"role_soldier", "idle", "front"],
	&"post_catwalk_left": [&"role_soldier", "idle", "front"],
	&"post_catwalk_right": [&"role_soldier", "idle", "front"],
}


## Post marker to the id who stands there in [param state]: staff in the Gate hall (in the Gate
## Room, M16-07: MusterRules.in_hall) in roster order, leaving out [param busy] and the expedition
## team;
## [param posts] maps a post to [role, pose, facing]. Nobody stands at the drone station before its
## bay is built. Empty during an incursion.
static func post_crew(
	state: GameState, busy: Array[StringName], posts: Dictionary[StringName, Array]
) -> Dictionary[StringName, StringName]:
	var crew: Dictionary[StringName, StringName] = {}
	if state == null or state.incursion.phase != IncursionState.Phase.NONE:
		return crew
	var used: Array[StringName] = busy.duplicate()
	used.append_array(state.expeditions.away_ids())
	for spot: StringName in posts:
		if spot == STATION_POST and not DroneRules.has_bay(state):
			continue
		for person: PersonState in state.staff.people:
			if person.role != posts[spot][0] or person.id in used:
				continue
			var shown: bool = (
				person.is_on_base(state.clock.tick) and not person.appearance.is_empty()
			)
			if shown and MusterRules.in_hall(state, person):
				crew[spot] = person.id
				used.append(person.id)
				break
	return crew


## Length of [param path] in metres.
static func length(path: PackedVector3Array) -> float:
	var total: float = 0.0
	for i: int in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	return total


## The point [param distance] metres along [param path] (its end past the end).
static func along(path: PackedVector3Array, distance: float) -> Vector3:
	var left: float = maxf(0.0, distance)
	for i: int in range(1, path.size()):
		var seg: float = path[i - 1].distance_to(path[i])
		if left <= seg and seg > 0.0:
			return path[i - 1].lerp(path[i], left / seg)
		left -= seg
	return path[path.size() - 1]


## Ids of the [param team] (names, leader first) an event says went to or came from [param world]:
## those on the newest trip page of the world with that team, else by name (ids_of()).
static func team_ids(state: GameState, world: StringName, team: Array) -> Array[StringName]:
	if state == null:
		return []
	var pages: Array[TripPage] = TripPages.of_world(state, world)
	pages.reverse()
	for page: TripPage in pages:
		var ids: Array[StringName] = []
		var names: Array[String] = []
		for member: Dictionary in page.people:
			ids.append(StringName(str(member["id"])))
			names.append(str(member["name"]))
		if names == Array(team, TYPE_STRING, &"", null):
			return ids
	return ids_of(state, team)


## Ids of the people named in [param team] (events carry names or ids), in that order; nobody
## twice.
static func ids_of(state: GameState, team: Array) -> Array[StringName]:
	var ids: Array[StringName] = []
	if state == null:
		return ids
	for entry: Variant in team:
		for person: PersonState in state.staff.people:
			if person.id in ids:
				continue
			if person.name == str(entry) or person.id == StringName(str(entry)):
				ids.append(person.id)
				break
	return ids


## Ids of everyone on the roster of [param state].
static func roster(state: GameState) -> Array[StringName]:
	var ids: Array[StringName] = []
	for person: PersonState in state.staff.people:
		ids.append(person.id)
	return ids
