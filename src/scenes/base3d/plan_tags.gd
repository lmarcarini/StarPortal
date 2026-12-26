class_name PlanTags
extends Control
## The tags over the 3D rooms (M16-12), drawn in screen space from the projected room
## positions so they keep one pixel size at every zoom. Rooms are told apart by their floor and
## light ([RoomFinish]), so a room that simply runs has no tag until it is pointed at. A tag
## shows when there is more to say: a site's name and progress, a room that is off, NO WAY IN,
## the MW in POWER mode, the places taken in STAFF mode. A small room gets a shorter tag: the
## name cut to fit, then the lamp alone. Squads get their numbered square. Reads the plan's
## state only; the text comes from [PlanTile], the same as the 2D plan.
## Design: docs/content/base-3d.md section 2

const TAG_HEIGHT: float = 26.0
const PAD: float = 8.0
const LAMP: float = 5.0
const FONT_PX: int = 15
const MIN_FULL_PX: float = 110.0
const MIN_NAME_PX: float = 46.0
## A tag's name may be this wide even over a small room, pixels.
const MIN_NAME_ROOM_PX: float = 170.0
const SPAN_FUDGE: float = 1.4
const _FILL: Color = Color(0.1, 0.11, 0.1, 0.86)

var _camera: BaseCamera = null
var _plan: BasePlan = null
## The room under the pointer or the cursor.
var _pointed: StringName = &""


func _init() -> void:
	name = &"PlanTags"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Draws tags for [param plan] as seen by [param camera].
func bind(camera: BaseCamera, plan: BasePlan) -> void:
	_camera = camera
	_plan = plan


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var simulation: Simulation = SimClock.simulation
	if _camera == null or _plan == null or simulation == null:
		return
	var state: GameState = simulation.state
	_pointed = _plan.pointed_room()
	for room: RoomState in _lit_last(BaseRules.rooms_on_level(state.base, _plan.level)):
		var def: RoomDef = state.room_defs.get(room.def_id)
		if def != null and room.def_id != StartingBase.CORRIDOR_DEF:
			_draw_room(state, room, def)
	_draw_squads(state)
	_draw_intruders(state)


## [param rooms] with the lit and the pointed-at room last, so no other tag covers theirs.
func _lit_last(rooms: Array[RoomState]) -> Array[RoomState]:
	var out: Array[RoomState] = rooms.duplicate()
	for room: RoomState in rooms:
		if room.id == _plan.lit_room or room.id == _pointed:
			out.erase(room)
			out.append(room)
	return out


## The screen position of [param cells]' centre at height [param height] metres.
func screen_of(cells: Rect2i, height: float) -> Vector2:
	var middle: Vector2 = Vector2(cells.position) + Vector2(cells.size - Vector2i.ONE) * 0.5
	var world := Vector3(middle.x * BaseKit.CELL_M, height, middle.y * BaseKit.CELL_M)
	return _camera.unproject_position(world)


## The rough width on screen of a room of [param cells], pixels.
func span_px(cells: Rect2i) -> float:
	var per_metre: float = size.y / maxf(0.1, _camera.size)
	return (cells.size.x + cells.size.y) * 0.5 * BaseKit.CELL_M * per_metre * SPAN_FUDGE


## The first line of a tag: the lamp state aside, the name and the count or MW, cut to
## [param room_px] when the room is small.
func lines(tile: PlanTile, room_px: float) -> Array[String]:
	if room_px < MIN_NAME_PX:
		return []
	var tail: String = _tail(tile)
	var head: String = tile.name
	if room_px < MIN_FULL_PX:
		tail = ""
	head = _fit(head, maxf(room_px, MIN_NAME_ROOM_PX) - 2.0 * PAD - LAMP * 2.0)
	return [head, tail]


## Whether [param tile] has something to say beyond its name; [param staffing] is
## the STAFF mode.
static func has_news(tile: PlanTile, staffing: bool) -> bool:
	if tile.state != &"on" or tile.no_way_in:
		return true
	if tile.power_view:
		return not tile.mw.is_empty()
	return staffing and tile.slots > 0


func _tail(tile: PlanTile) -> String:
	if tile.power_view:
		return tile.mw
	if tile.state == &"site":
		return tile.caption
	return "" if tile.slots <= 0 else "%d/%d" % [tile.letters.size(), tile.slots]


func _fit(text: String, room_px: float) -> String:
	var style: RefText = _style(RefPaint.TEXT)
	if style.width(text) <= room_px:
		return text
	while text.length() > 1 and style.width(text + "…") > room_px:
		text = text.left(text.length() - 1)
	return text + "…"


func _draw_room(state: GameState, room: RoomState, def: RoomDef) -> void:
	var cells: Rect2i = BaseRules.footprint(room, def)
	var tile: PlanTile = PlanTile.of(room, def, state, _plan.progress_of(room.id))
	tile.power_view = _plan.power_view
	var at: Vector2 = screen_of(cells, ShellRules.WALL_HEIGHT_M * 1.4)
	var room_px: float = span_px(cells)
	var pointed: bool = room.id == _pointed or room.id == _plan.lit_room
	if not has_news(tile, _plan.staff_layer.tint) and not pointed:
		return
	var parts: Array[String] = lines(tile, room_px)
	var lit: Color = _lamp_colour(tile)
	if parts.is_empty():
		_lamp(at, tile, lit)
		return
	var style: RefText = _style(RefPaint.TEXT)
	var width: float = PAD * 2.0 + LAMP * 2.0 + 6.0 + style.width(parts[0])
	if not parts[1].is_empty():
		width += 10.0 + style.width(parts[1])
	var box := Rect2(at - Vector2(width * 0.5, TAG_HEIGHT), Vector2(width, TAG_HEIGHT))
	_plate(box)
	if room.id == _plan.lit_room:
		draw_rect(box.grow(2.0), PlanOverlay3D.LIT, false, 3.0)
	_lamp(box.position + Vector2(PAD + LAMP, TAG_HEIGHT * 0.5), tile, lit)
	var x: float = box.position.x + PAD + LAMP * 2.0 + 6.0
	var mid: float = box.position.y + TAG_HEIGHT * 0.5
	style.draw(self, Vector2(x, mid), parts[0], "lm")
	if not parts[1].is_empty():
		var tail: Color = RefPaint.AMBER if tile.power_view else RefPaint.DIM
		_style(tail).draw(self, Vector2(box.end.x - PAD, mid), parts[1], "rm")
	if tile.no_way_in:
		_no_way_in(box)


func _no_way_in(box: Rect2) -> void:
	var low := Rect2(box.position + Vector2(0.0, TAG_HEIGHT + 2.0), Vector2(box.size.x, 20.0))
	_plate(low)
	var at: Vector2 = low.position + Vector2(PAD + LAMP, 10.0)
	RefPaint.lamp_on(self, at, LAMP, RefPaint.RED)
	var text: String = TranslationServer.translate(&"ROOM_NO_WAY_IN")
	_style(RefPaint.RED).draw(self, at + Vector2(LAMP + 8.0, 0.0), text, "lm")


func _lamp_colour(tile: PlanTile) -> Color:
	if tile.state == &"on":
		return RefPaint.GREEN
	return RefPaint.AMBER if tile.state == &"site" else Color(0, 0, 0, 0)


func _lamp(at: Vector2, tile: PlanTile, ink: Color) -> void:
	if tile.state == &"off":
		RefPaint.lamp_off(self, at, LAMP, true)
	else:
		RefPaint.lamp_on(self, at, LAMP, ink)


func _plate(box: Rect2) -> void:
	draw_rect(box.grow(2.0), Color(0, 0, 0, 0.6))
	draw_rect(box, _FILL)
	draw_rect(box, RefPaint.BEVEL, false, 1.5)


func _style(ink: Color) -> RefText:
	return RefText.make(RefText.LABEL, FONT_PX, ink, 1.0)


func _draw_squads(state: GameState) -> void:
	var picked: SquadState = state.security.squad_of(_plan.security_layer.preview_squad)
	for squad: SquadState in state.security.squads:
		if squad.pos.z != _plan.level:
			continue
		var cell := Rect2i(Vector2i(squad.pos.x, squad.pos.y), Vector2i.ONE)
		var number: int = SquadRules.number_of(state, squad.post_room)
		SecurityMarks.tag(self, screen_of(cell, 2.9), number, squad == picked)


# Intruder groups SightRules can see: a red diamond with the count over their cell; where a
# group was last seen, a hollow diamond that fades.
func _draw_intruders(state: GameState) -> void:
	var font: Font = UiThemeBuilder.data_font()
	for group: IntruderGroup in state.incursion.groups:
		var cell: Vector3i = group.pos()
		if cell.z != _plan.level or group.standing().is_empty():
			continue
		if SightRules.visible(state, group):
			SecurityMarks.diamond(self, _intruder_at(cell), group.standing().size(), font, true)
	for index: int in _plan.security_layer.last_seen:
		var sighting: Array = _plan.security_layer.last_seen[index]
		var seen: Vector3i = sighting[0]
		var seen_tick: int = sighting[1]
		var since: int = state.clock.tick - seen_tick
		if seen.z == _plan.level and since > 0 and since < SightRules.FADE_TICKS:
			var alpha: float = 1.0 - float(since) / float(SightRules.FADE_TICKS)
			SecurityMarks.faded(self, _intruder_at(seen), alpha)


func _intruder_at(cell: Vector3i) -> Vector2:
	return screen_of(Rect2i(Vector2i(cell.x, cell.y), Vector2i.ONE), 2.2)
