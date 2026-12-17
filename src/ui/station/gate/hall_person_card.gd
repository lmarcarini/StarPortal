class_name HallPersonCard
extends Node
## The PersonCard over the Gate hall's staff (owner playtest 2026-12-09): hovering one of
## TeamOnRamp's sprites (a real person at a post, on the ramp or walking) shows their card by
## the pointer; clicking one pins it until a click elsewhere. Never takes the click. The card is
## a child of the station view it follows. Nothing shows while a screen covers the hall.
## Bible: docs/content/m26-staff-and-money.md section 6

## Pixels from a sprite (feet to head) within which the pointer picks it.
const PICK_PX: float = 18.0
## Height of a sprite's head above its feet, in metres.
const HEAD_M: float = 1.8

var _station: StationScene = null
var _view: Control = null
var _simulation: Simulation = null
var _card := PersonCard.new()


## Follows the staff of [param station]'s hall, drawing the card on [param view].
func bind(station: StationScene, view: Control) -> void:
	_station = station
	_view = view
	if _card.get_parent() == null:
		view.add_child(_card)


## Reads people from [param simulation].
func setup(simulation: Simulation) -> void:
	_simulation = simulation


## The card.
func get_card() -> PersonCard:
	return _card


## The person whose sprite is under [param point] (the station's pixels), or &"".
func person_at(point: Vector2) -> StringName:
	var best: StringName = &""
	var best_gap: float = PICK_PX
	for sprite: StaffSprite3D in _sprites():
		var feet: Vector2 = _project(sprite.global_position)
		var head: Vector2 = _project(sprite.global_position + Vector3(0.0, HEAD_M, 0.0))
		var gap: float = point.distance_to(
			Geometry2D.get_closest_point_to_segment(point, feet, head)
		)
		if gap <= best_gap:
			best = sprite.person_id
			best_gap = gap
	return best


func _process(_delta: float) -> void:
	if _station == null or _view == null or not _view.is_visible_in_tree() or _is_covered():
		if _card.visible:
			_card.visible = false
		return
	var local: Vector2 = _station.get_local_mouse_position()
	var inside: bool = Rect2(Vector2.ZERO, _station.size).has_point(local)
	var hovered: StringName = person_at(local) if inside else &""
	var at: Vector2 = local
	for sprite: StaffSprite3D in _sprites():
		if sprite.person_id == _card.pinned():
			at = _project(sprite.global_position + Vector3(0.0, HEAD_M, 0.0))
	var state: GameState = _simulation.state if _simulation != null else null
	var offset: Vector2 = _station.global_position - _view.global_position
	_card.follow(state, hovered, at + offset, Rect2(Vector2.ZERO, _view.size))


func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if _station == null or click == null or not click.pressed:
		return
	if click.button_index != MOUSE_BUTTON_LEFT or not _station.is_visible_in_tree():
		return
	if _is_covered():
		return
	var local: Vector2 = _station.get_local_mouse_position()
	if Rect2(Vector2.ZERO, _station.size).has_point(local):
		_card.click(person_at(local))


## True while a screen covers the hall (the alien panel, the team report, the Drone's flight);
## the portal view still shows the ramp, so its staff keep their cards there.
func _is_covered() -> bool:
	var gate: GateStationView = _view as GateStationView
	return CoverShield.covered(get_tree(), gate.portal if gate != null else null)


func _sprites() -> Array[StaffSprite3D]:
	var found: Array[StaffSprite3D] = []
	var view: Station3D = _station.get_3d() if _station != null else null
	if view == null or view.get_root() == null:
		return found
	var ramp: Node = view.get_root().get_node_or_null(^"TeamOnRamp")
	if ramp == null:
		return found
	for child: Node in ramp.get_children():
		var sprite := child as StaffSprite3D
		if sprite != null and sprite.is_visible_in_tree() and sprite.person_id != &"":
			found.append(sprite)
	return found


func _project(world: Vector3) -> Vector2:
	return _station.get_3d().project(world)
