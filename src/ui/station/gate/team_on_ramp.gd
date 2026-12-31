class_name TeamOnRamp
extends Node3D
## The Gate hall's people as 2D-HD billboards ([StaffSprite3D], one per person): while the
## mission sheet is open the team being planned stands on the ramp (markers ramp_slot_*),
## facing the Ring; on GO (team_sent) the send-off plays (RampSendOff, at most 8 s): those not
## on the ramp appear at the blast door and hurry to a slot, then all walk up into the horizon.
## A returning team (team_returned) steps out of the horizon and walks down the ramp to the
## blast door, the injured slower. Staff on base stand at the hall's posts (markers post_*): a
## scientist at the Drone's station, soldiers at the door and on the catwalks. Sheets are built
## lazily (StaffSprite3D's queue). The leader walks first, out and home, under a chevron in the
## purpose colour (RampLeaderMark). Finds the mission sheet through the view above the Station3D.
## The ramp team is the planned team's members in the Gate Room (RampMuster); the others are
## drawn when they arrive: in at the blast door, then to their slot.
## Bible: docs/content/interface-reference.md section 7; portraits.md; base-3d.md section 8

## Someone of a team going out touches the horizon, their feet at [param at] (global).
signal went_through(at: Vector3)

## Walking speed, metres per second; the injured walk at INJURED_SHARE of it.
const SPEED: float = 1.3
const INJURED_SHARE: float = 0.55
## Seconds between two team members setting off.
const STAGGER: float = 0.7
## Seconds the ramp team waits after the sheet closes for team_sent before leaving.
const GRACE: float = 1.5
## Seconds between two reads of who stands at the posts.
const POST_SECONDS: float = 2.0
## Ramp slots and how far behind the ramp top (towards the Ring) the horizon is.
const SLOTS: int = 4
const HORIZON_DEPTH: float = 1.3

var _sprites: Dictionary[StringName, StaffSprite3D] = {}
var _walks: Dictionary[StringName, RampSendOff.Leg] = {}
var _ramp: Array[StringName] = []
var _slots: Dictionary[StringName, int] = {}
var _posts: Dictionary[StringName, StringName] = {}
## Members of the last team sent or back with no sprite (no appearance record).
var _unshown: int = 0
var _grace: float = 0.0
var _mark := RampLeaderMark.new()
var _post_in: float = 0.0
## The mission sheet (a MissionSheet; untyped so the hall loads without the UI scripts).
var _sheet: Control = null
var _camera: Camera3D = null


## Autoloads are looked up by path: the content validator loads the hall without them.
func _enter_tree() -> void:
	var bus: Node = get_node_or_null(^"/root/EventBus")
	if bus != null:
		bus.connect(&"team_sent", _on_team_sent)
		bus.connect(&"team_returned", _on_team_returned)


func _exit_tree() -> void:
	var bus: Node = get_node_or_null(^"/root/EventBus")
	if bus != null and bus.is_connected(&"team_sent", _on_team_sent):
		bus.disconnect(&"team_sent", _on_team_sent)
		bus.disconnect(&"team_returned", _on_team_returned)


func _ready() -> void:
	_camera = get_viewport().get_camera_3d()
	var view: Node = get_viewport().get_parent()
	while view != null and not view.has_method(&"get_mission_sheet"):
		view = view.get_parent()
	if view != null:
		var found: Object = view.call(&"get_mission_sheet")
		_sheet = found as Control


## The sprite of [param id], or null.
func sprite_of(id: StringName) -> StaffSprite3D:
	return _sprites.get(id, null)


## The ids standing on the ramp now.
func ramp_team() -> Array[StringName]:
	return _ramp


## Members of the team walking now who have no sprite (FloorActors3D draws them).
func unshown() -> int:
	return _unshown


## True when someone stands at post [param spot] (a post_* marker name).
func covers_post(spot: StringName) -> bool:
	return _posts.has(spot)


## The ids walking now.
func walkers() -> Array[StringName]:
	return _walks.keys()


## Post marker to the id standing there.
func posts() -> Dictionary[StringName, StringName]:
	return _posts


## Stands [param ids] on the ramp (empty clears it); people already walking are left alone. With
## [param enter] those who were not on it walk in from the blast door to their slot, else they
## stand there at once. Without the mission sheet open the ramp clears after GRACE seconds.
func show_ramp_team(ids: Array[StringName], enter: bool = false) -> void:
	if ids == _ramp:
		return
	var old: Array[StringName] = _ramp
	_ramp = ids.duplicate()
	_grace = GRACE
	for id: StringName in old:
		if not id in _ramp:
			_slots.erase(id)
			_hide(id)
	for id: StringName in _ramp:
		var sprite: StaffSprite3D = _sprite_for(id)
		if sprite == null or _walks.has(id):
			continue
		_release_post(id)
		if enter and not id in old:
			_enter(id, _slot_of(id))
		elif not id in old:
			sprite.position = slot(_slot_of(id))
			sprite.set_pose("idle", "back")
			sprite.set_wanted(true)


# Walks [param id] in from the blast door, round the rails' end, to ramp slot [param index].
func _enter(id: StringName, index: int) -> void:
	var way: PackedVector3Array = RampSendOff.way_in(_ramp_path(), _door())
	way.append_array([_ramp_path()[1], slot(index)])
	_start(id, way, _walks.size())


# The ramp slot of [param id]: the one it had, else the lowest free (the last when all are taken).
func _slot_of(id: StringName) -> int:
	if _slots.has(id):
		return _slots[id]
	for index: int in SLOTS:
		if not index in _slots.values():
			_slots[id] = index
			return index
	_slots[id] = SLOTS - 1
	return SLOTS - 1


## Sends [param ids] through (RampSendOff): who is not on the ramp is put at the blast door and
## hurries to a free slot, then all walk up into the horizon together. Returns how many have a
## sprite (the rest have no appearance record).
func send(ids: Array[StringName]) -> int:
	var shown: Array[StringName] = []
	var starts: Array[Vector3] = []
	var slots: Array[Vector3] = []
	for id: StringName in ids:
		var sprite: StaffSprite3D = _sprite_for(id)
		if sprite == null:
			continue
		_release_post(id)
		var on_ramp: bool = id in _ramp and not _walks.has(id)
		var door: Vector3 = _door() + Vector3(0, 0, 0.6 * shown.size())
		starts.append(sprite.position if on_ramp else door)
		slots.append(sprite.position if on_ramp else slot(_slot_of(id)))
		shown.append(id)
	var legs: Array[Array] = RampSendOff.plan(starts, slots, _ramp_path(), HORIZON_DEPTH)
	for i: int in shown.size():
		_send_off(shown[i], legs[i])
	_ramp.clear()
	_slots.clear()
	return shown.size()


func _send_off(id: StringName, legs: Array) -> void:
	var form_up: RampSendOff.Leg = legs[0]
	var walk_in: RampSendOff.Leg = legs[1]
	if form_up != null:
		form_up.next = walk_in
	_walks[id] = form_up if form_up != null else walk_in
	_sprites[id].position = _walks[id].path[0]
	_sprites[id].set_wanted(true)


## Brings [param ids] out of the horizon and down the ramp to the blast door; the people in
## [param injured] walk slower. Returns how many have a sprite.
func bring_back(ids: Array[StringName], injured: Array[StringName]) -> int:
	var ramp: PackedVector3Array = _ramp_path()
	var shown: int = 0
	for i: int in ids.size():
		if _sprite_for(ids[i]) == null:
			continue
		shown += 1
		_release_post(ids[i])
		var path: PackedVector3Array = RampSendOff.home_path(ramp, _door(), i, HORIZON_DEPTH)
		var walk: RampSendOff.Leg = _start(ids[i], path, i)
		walk.speed = SPEED * (INJURED_SHARE if ids[i] in injured else 1.0)
		_sprites[ids[i]].set_limp(ids[i] in injured)
	return shown


## Moves the walkers on by [param delta] seconds and keeps the ramp and posts in step.
func advance(delta: float) -> void:
	_follow_sheet(delta)
	for id: StringName in _walks.keys():
		_step(id, _walks[id], delta)
	_mark.update(_sprites, _ramp, _walks.keys(), _sheet)
	_post_in -= delta
	if _post_in <= 0.0:
		_post_in = POST_SECONDS
		_forget_gone(_state())
		refresh_posts(_state())


## Frees the sprites of people no longer on the roster (died, left).
func _forget_gone(state: GameState) -> void:
	if state == null:
		return
	var roster: Array[StringName] = RampCrew.roster(state)
	for id: StringName in _sprites.keys():
		if id in roster:
			continue
		_walks.erase(id)
		_ramp.erase(id)
		_release_post(id)
		_sprites[id].queue_free()
		_sprites.erase(id)


## Puts staff on base (not away, not on the ramp, not walking) at the posts of [param state].
func refresh_posts(state: GameState) -> void:
	var people: Dictionary[StringName, StringName] = RampCrew.post_crew(
		state, _busy(), RampCrew.POSTS
	)
	for spot: StringName in _posts:
		if people.get(spot, &"") != _posts[spot]:
			_hide(_posts[spot])
	_posts = people
	for spot: StringName in _posts:
		var sprite: StaffSprite3D = _sprite_for(_posts[spot])
		var node: Node3D = get_parent().find_child(String(spot), true, false) as Node3D
		if sprite == null or node == null:
			continue
		sprite.position = to_local(node.global_position)
		var look: Array = RampCrew.POSTS[spot]
		sprite.set_pose(str(look[1]), str(look[2]))
		sprite.set_wanted(true)


## Where ramp slot [param index] is (marker ramp_slot_<index>, else spaced on the ramp).
func slot(index: int) -> Vector3:
	var ramp: PackedVector3Array = _ramp_path()
	var fallback: Vector3 = ramp[0].lerp(ramp[1], 0.3 + 0.18 * index)
	return _marker_at(StringName("ramp_slot_%d" % index), fallback)


func _process(delta: float) -> void:
	advance(delta)


func _follow_sheet(delta: float) -> void:
	var state: GameState = _state()
	var open: bool = _sheet != null and _sheet.is_visible_in_tree() and not _sheet.call(&"is_order")
	var draft: Object = _sheet.call(&"get_draft") if open else null
	var people: Array = draft.get(&"people") if draft != null else []
	var picked: Array[StringName] = []
	picked.assign(people)
	var planned: Array[StringName] = RampMuster.planned(state, picked, draft != null)
	if not planned.is_empty():
		var places: Array[StringName] = []
		places.assign(planned.slice(0, SLOTS))
		show_ramp_team(RampMuster.present(state, places), true)
		_grace = GRACE
		return
	_grace -= delta
	if _grace <= 0.0 and not _ramp.is_empty():
		show_ramp_team([])


func _start(id: StringName, path: PackedVector3Array, order: int) -> RampSendOff.Leg:
	var walk := RampSendOff.Leg.new()
	walk.path = path
	walk.delay = STAGGER * order
	_walks[id] = walk
	var sprite: StaffSprite3D = _sprites[id]
	sprite.position = path[0]
	sprite.set_wanted(not _from_horizon(path))
	return walk


func _step(id: StringName, walk: RampSendOff.Leg, delta: float) -> void:
	var sprite: StaffSprite3D = _sprites[id]
	if walk.delay > 0.0:
		walk.delay -= delta
		return
	walk.travelled += walk.speed * delta
	sprite.speed_scale = walk.speed / SPEED
	var at: Vector3 = RampCrew.along(walk.path, walk.travelled)
	var motion: Vector3 = at - sprite.position
	sprite.position = at
	sprite.face_motion(motion, _camera)
	sprite.set_wanted(walk.travelled > HORIZON_DEPTH or not _from_horizon(walk.path))
	if walk.touches_horizon():
		went_through.emit(sprite.global_position)
	if walk.travelled >= RampCrew.length(walk.path):
		if walk.next != null:
			_walks[id] = walk.next
			return
		_walks.erase(id)
		if id in _ramp:
			sprite.set_pose("idle", "back")
		_hide(id)


func _from_horizon(path: PackedVector3Array) -> bool:
	return path[0].z < _ramp_path()[0].z


func _on_team_sent(world: StringName, purpose: int, team: Array) -> void:
	var ids: Array[StringName] = RampCrew.team_ids(_state(), world, team)
	if ids.is_empty():
		ids = _ramp.duplicate()
	_mark.lead(ids, purpose)
	_unshown = maxi(0, team.size() - send(ids))


func _on_team_returned(world: StringName, purpose: int, _success: bool, team: Array) -> void:
	var ids: Array[StringName] = RampCrew.team_ids(_state(), world, team)
	_mark.lead(ids, purpose)
	var injured: Array[StringName] = []
	var state: GameState = _state()
	for person: PersonState in state.staff.people if state != null else []:
		if person.id in ids and person.is_injured():
			injured.append(person.id)
	_unshown = maxi(0, team.size() - bring_back(ids, injured))


## The one person who wears the leader's mark now (M9-07), or &"".
func leader_marked() -> StringName:
	return _mark.marked


func _sprite_for(id: StringName) -> StaffSprite3D:
	var record: Dictionary = _record_of(id)
	if record.is_empty():
		return null
	if not _sprites.has(id):
		var sprite: StaffSprite3D = PeopleStyle.new_person()
		sprite.name = "Staff_%s" % id
		add_child(sprite)
		_sprites[id] = sprite
	_sprites[id].show_person(id, record)
	return _sprites[id]


func _record_of(id: StringName) -> Dictionary:
	var state: GameState = _state()
	var person: PersonState = state.staff.find_person(id) if state != null else null
	return {} if person == null else person.appearance


func _hide(id: StringName) -> void:
	if _sprites.has(id) and not _walks.has(id) and not id in _ramp:
		_sprites[id].set_wanted(false)


func _release_post(id: StringName) -> void:
	for spot: StringName in _posts.keys():
		if _posts[spot] == id:
			_posts.erase(spot)


func _busy() -> Array[StringName]:
	var busy: Array[StringName] = _ramp.duplicate()
	for id: StringName in _walks:
		busy.append(id)
	return busy


func _ramp_path() -> PackedVector3Array:
	var path: Path3D = get_parent().find_child("ramp", true, false) as Path3D
	if path == null or path.curve == null or path.curve.point_count < 2:
		return PackedVector3Array([Vector3(0, 0.9, 1.1), Vector3(0, 0, 8.1)])
	var out := PackedVector3Array()
	for i: int in path.curve.point_count:
		out.append(to_local(path.global_transform * path.curve.get_point_position(i)))
	return out


func _door() -> Vector3:
	return _marker_at(&"door_left", Vector3(-13.6, 0, 1.3))


func _marker_at(marker_name: StringName, fallback: Vector3) -> Vector3:
	var node: Node3D = get_parent().find_child(String(marker_name), true, false) as Node3D
	return to_local(node.global_position) if node != null else fallback


func _state() -> GameState:
	var clock: Node = get_node_or_null(^"/root/SimClock")
	var simulation: Object = clock.get(&"simulation") if clock != null else null
	var state: Object = simulation.get(&"state") if simulation != null else null
	return state as GameState
