class_name BasePeople3D
extends Node3D
## The people of the base in the 3D cut-away (M16-13): one StaffSprite3D figure (the Gate hall's
## 2D-HD billboards, 1.8 m tall on the 3 m cells) for each person on the level shown who is not
## away. A walking person is drawn where the simulation has put them, moved smoothly from cell to
## cell between ticks (CellMotion, shared with the 2D plan's tokens) and turned the way they go;
## a person at work stands on a work spot of their room, one resting in Quarters on a bed spot,
## and two chatting in a corridor face each other (PeopleSpots). Moving between a spot and the
## corridor is a short glide (PersonFigure). Sheets are built lazily by StaffSprite3D, one a frame
## for everybody, and a figure is only made once its person shows on the level. The view calls
## [method step] every frame with the simulation's state; nothing is allocated per frame.
## Design: docs/content/base-3d.md section 4

## Pixels from a figure (feet to head) within which a point picks it.
const PICK_PX: float = 16.0
## Height of a person's head, in metres.
## Scale of a figure against the sprite's natural size, so a person reads at the base's zoom.
const FIGURE_SCALE: float = 1.3
const HEAD_M: float = 1.8 * FIGURE_SCALE
## Longest path, in cells, a glide follows; over a longer one, or none, the figure jumps.
const MAX_TRAIL: int = 48
## Radius, metres, of the dark disc under a figure's feet (before the figure's scale).
const BLOB_RADIUS: float = 0.34

var _level: int = 1
var _dressing: BaseDressing3D = null
var _camera: Camera3D = null
var _state: GameState = null
var _tick: int = -1
var _dirty: bool = true
var _motion := CellMotion.new()
var _stands: Dictionary[StringName, PeopleSpots.Stand] = {}
var _figures: Dictionary[StringName, PersonFigure] = {}
var _lifted: StringName = &""
var _basis: Basis = Basis.IDENTITY


func _enter_tree() -> void:
	EventBus.staff_changed.connect(_mark_dirty)
	EventBus.game_loaded.connect(_on_loaded)


func _exit_tree() -> void:
	EventBus.staff_changed.disconnect(_mark_dirty)
	EventBus.game_loaded.disconnect(_on_loaded)


## Draws people over [param dressing]'s rooms (their work spots) as seen by [param camera].
func bind(dressing: BaseDressing3D, camera: Camera3D) -> void:
	_dressing = dressing
	_camera = camera


## Shows the people of level [param level]; the figures jump to where they belong.
func show_level(level: int) -> void:
	_level = level
	_dirty = true
	for figure: PersonFigure in _figures.values():
		figure.fresh = true


## Moves every figure to where [param state] puts its person [param fraction] (0 to 1, the clock's
## tick fraction) of the way from the last tick to this one, [param delta] seconds after the last
## call. Reads who is where once a tick, and when staff change.
func step(state: GameState, delta: float, fraction: float) -> void:
	if state == null:
		return
	if state != _state:
		_reset(state)
	if _dirty or state.clock.tick != _tick:
		_sync(state)
	_basis = _camera.global_transform.basis if _camera != null else Basis.IDENTITY
	for id: StringName in _figures:
		_move(_figures[id], id, delta, fraction)


## The figure of [param person_id], or null while the person was never shown.
func figure_of(person_id: StringName) -> PersonFigure:
	return _figures.get(person_id)


## How many figures are shown now.
func shown_count() -> int:
	var total: int = 0
	for figure: PersonFigure in _figures.values():
		total += 1 if figure.visible else 0
	return total


## The person whose figure is under [param point] (the 3D view's pixels, as the camera sees it),
## or &"". The nearest to the point wins.
func person_at(point: Vector2) -> StringName:
	if _camera == null:
		return &""
	var best: StringName = &""
	var best_gap: float = PICK_PX
	for id: StringName in _figures:
		var figure: PersonFigure = _figures[id]
		if not figure.visible:
			continue
		var gap: float = _screen_gap(figure.shown, point)
		if gap <= best_gap:
			best = id
			best_gap = gap
	return best


## Lifts [param person_id]'s figure (it is being dragged to a room); &"" puts it down.
func set_lifted(person_id: StringName) -> void:
	if person_id == _lifted:
		return
	_tint(_lifted, 1.0)
	_lifted = person_id
	_tint(_lifted, 0.55)


func _screen_gap(feet: Vector3, point: Vector2) -> float:
	var head: Vector3 = feet + Vector3(0.0, HEAD_M, 0.0)
	if _camera.is_position_behind(feet):
		return INF
	var low: Vector2 = _camera.unproject_position(feet)
	var high: Vector2 = _camera.unproject_position(head)
	return point.distance_to(Geometry2D.get_closest_point_to_segment(point, low, high))


func _tint(person_id: StringName, alpha: float) -> void:
	var figure: PersonFigure = _figures.get(person_id)
	if figure != null and figure.sprite != null:
		figure.sprite.modulate.a = alpha


func _reset(state: GameState) -> void:
	_state = state
	_motion.reset()
	for figure: PersonFigure in _figures.values():
		if figure.sprite != null:
			figure.sprite.queue_free()
	_figures.clear()
	_dirty = true


# Reads the tick: where everybody is and where they stand still; makes or drops figures.
func _sync(state: GameState) -> void:
	_tick = state.clock.tick
	_dirty = false
	_motion.observe(state)
	_stands = PeopleSpots.compute(state, _spots_of, _rests_of)
	for id: StringName in _figures.keys():
		if state.staff.find_person(id) == null:
			_drop(id)
	for id: StringName in _motion.ids():
		var figure: PersonFigure = _figures.get(id)
		if figure == null:
			figure = PersonFigure.new()
			_figures[id] = figure
		var stand: PeopleSpots.Stand = _stands.get(id)
		var settled: bool = stand != null and stand.fixed
		var was: bool = figure.stand != null and figure.stand.fixed
		var moved: bool = (
			settled and was and not stand.position.is_equal_approx(figure.stand.position)
		)
		figure.retarget = figure.retarget or settled != was or moved
		figure.stand = stand
	for person: PersonState in state.staff.people:
		var figure: PersonFigure = _figures.get(person.id)
		if figure != null and figure.sprite != null:
			figure.sprite.set_limp(person.is_injured())


func _spots_of(room: RoomState) -> Array[Dictionary]:
	if _dressing == null:
		return [] as Array[Dictionary]
	return _dressing.work_spots(room)


func _rests_of(room: RoomState) -> Array[Dictionary]:
	if _dressing == null:
		return [] as Array[Dictionary]
	return _dressing.rest_spots(room)


func _drop(id: StringName) -> void:
	var figure: PersonFigure = _figures[id]
	if figure.sprite != null:
		figure.sprite.queue_free()
	_figures.erase(id)
	_motion.forget(id)


func _move(figure: PersonFigure, id: StringName, delta: float, fraction: float) -> void:
	var placed: bool = _motion.is_placed(id)
	var here: Vector3 = _motion.sample(id, fraction) if placed else Vector3.ZERO
	var on_level: bool = placed and int(here.z) == _level
	if not on_level:
		_show(figure, id, false)
		figure.fresh = true
		return
	if not _show(figure, id, true):
		return
	var settled: bool = figure.stand != null and figure.stand.fixed
	var target: Vector3 = (
		figure.stand.position if settled else PlanPicker.to_world(Vector2(here.x, here.y))
	)
	if (figure.retarget or figure.gliding) and not figure.fresh:
		_lay_trail(figure, target)
	var moved: float = figure.advance(target, delta)
	var pose: String = PeopleSpots.IDLE
	if moved > PersonFigure.STILL:
		pose = "walk"
	elif figure.stand != null:
		pose = figure.stand.pose
		_face_still(figure)
	figure.sprite.position = figure.shown + Vector3(0.0, 0.3 if id == _lifted else 0.0, 0.0)
	figure.pose_to(pose, _basis)
	if figure.sprite.get_body() != null:
		figure.sprite.get_body().face(figure.face)


# Leads the glide of [param figure] to the cell of [param target] along the base's paths: from
# where it is drawn when the glide starts, then on from the trail's end each time the target
# walks into another cell, so it never cuts a corner. Without a path the figure jumps.
func _lay_trail(figure: PersonFigure, target: Vector3) -> void:
	var end: Vector3i = _cell_at(target)
	if figure.retarget:
		figure.trail.clear()
		figure.trail_end = _cell_at(figure.shown)
	if figure.trail_end == end:
		return
	var path: PackedVector3Array = BasePaths.find(
		_state.base, figure.trail_end, end, _state.room_defs
	)
	if path.size() < 2 or path.size() > MAX_TRAIL:
		figure.fresh = true
		return
	figure.trail_end = end
	for index: int in range(1, path.size()):
		var from := Vector2(path[index - 1].x, path[index - 1].y)
		var to := Vector2(path[index].x, path[index].y)
		if index > 1:
			figure.trail.append(PlanPicker.to_world(from))
		# The middle of the border between the two cells, where a door stands.
		figure.trail.append(PlanPicker.to_world((from + to) * 0.5))


func _cell_at(world: Vector3) -> Vector3i:
	var spot: Vector2 = PlanPicker.to_spot(world)
	return Vector3i(floori(spot.x), floori(spot.y), _level)


# A figure standing still faces its stand's way, or its chat partner.
func _face_still(figure: PersonFigure) -> void:
	var stand: PeopleSpots.Stand = figure.stand
	var partner: PersonFigure = _figures.get(stand.partner)
	if partner != null and partner.visible:
		var toward: Vector3 = partner.shown - figure.shown
		if toward.length_squared() > PersonFigure.STILL:
			figure.face = toward.normalized()
	elif stand.face != Vector3.ZERO:
		figure.face = stand.face


# Makes the figure's sprite when first needed and shows or hides it; false when hiding, or when
# the person has no look (no appearance record) to draw.
func _show(figure: PersonFigure, id: StringName, on: bool) -> bool:
	if not on:
		if figure.visible:
			figure.visible = false
			figure.sprite.set_wanted(false)
		return false
	if figure.sprite == null:
		var person: PersonState = _state.staff.find_person(id)
		if person == null or person.appearance.is_empty():
			return false
		figure.sprite = PeopleStyle.new_person(PersonLook.FAR)
		figure.sprite.set_limp(person.is_injured())
		figure.sprite.name = "Person_%s" % id
		figure.sprite.scale = Vector3.ONE * FIGURE_SCALE
		figure.sprite.add_child(_blob())
		add_child(figure.sprite)
		figure.sprite.show_person(id, person.appearance)
	if not figure.visible:
		figure.visible = true
		figure.sprite.set_wanted(true)
		figure.fresh = true
	return true


func _mark_dirty(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	_dirty = true


func _on_loaded(_slot: StringName) -> void:
	_state = null


# A small dark disc on the floor under a figure's feet (its shadow blob).
static func _blob() -> MeshInstance3D:
	var disc := QuadMesh.new()
	disc.size = Vector2.ONE * BLOB_RADIUS * 2.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.0, 0.0, 0.0, 0.42)
	material.albedo_texture = _blob_texture()
	disc.material = material
	var node := MeshInstance3D.new()
	node.name = "Blob"
	node.mesh = disc
	node.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	node.position = Vector3(0.0, 0.03, 0.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _blob_texture() -> Texture2D:
	var fill := Gradient.new()
	fill.set_color(0, Color.WHITE)
	fill.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = fill
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 32
	texture.height = 32
	return texture
