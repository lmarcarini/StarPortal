class_name FloorNames3D
extends Node3D
## The rooms' names, painted on their floors in stencil letters: furniture and people stand on
## them, and they turn with the camera so they always read from the left, along the wall nearest
## the player. Each name is as large as its floor lets it be, on one line or two. Rebuilt only
## when the rooms, the level, the camera's quarter or the language change.
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)

const FONT: Font = preload("res://art/fonts/saira_stencil/SairaStencilOne-Regular.ttf")
const PAINT: Color = Color(0.23, 0.14, 0.06, 0.8)
const FONT_PX: int = 96
## Shares of the floor the name may take along it and across it.
const ALONG: float = 0.8
const ACROSS: float = 0.42
## Tallest letters, metres.
const MOST_LINE_M: float = 2.3
## Rooms whose name is too long for a floor.
const SHORT: Dictionary[StringName, StringName] = {
	&"room_control": &"BASE_FLOOR_CONTROL",
	&"room_power_plant": &"BASE_FLOOR_POWER",
	&"room_capacitor_bank": &"BASE_FLOOR_CHARGE",
	&"room_research_lab": &"BASE_FLOOR_LAB",
	&"room_personnel_office": &"BASE_FLOOR_PERSONNEL",
	&"room_xenotech_lab": &"BASE_FLOOR_XENOTECH",
	&"room_bio_lab": &"BASE_FLOOR_BIO",
	&"room_ready_room": &"BASE_FLOOR_READY",
	&"room_artefact_vault": &"BASE_FLOOR_VAULT",
}
## How far toward the player a name stands from the middle of its room, as a share of the room's
## depth: where that room's furniture leaves the floor clear.
const DOWN: Dictionary[StringName, float] = {
	&"room_gate": 0.2,
	&"room_research_lab": 0.24,
	&"room_quarters": 0.34,
	&"room_workshop": 0.1,
}
const DOWN_ELSE: float = 0.03
## Narrower names, where crates stand at both ends of the name's line.
const NARROW: Dictionary[StringName, float] = {&"room_quarters": 0.6}
## Height over the floor, metres.
const LIFT: float = 0.03

var _plan: BasePlan = null
var _camera: BaseCamera = null
var _signature: int = 0


func _init() -> void:
	name = &"FloorNames"


## Names the rooms of [param plan]'s level as seen by [param camera].
func bind(plan: BasePlan, camera: BaseCamera) -> void:
	_plan = plan
	_camera = camera


func _process(_delta: float) -> void:
	var simulation: Simulation = SimClock.simulation
	if _plan == null or simulation == null or not _plan.is_visible_in_tree():
		return
	var state: GameState = simulation.state
	var rooms: Array[RoomState] = BaseRules.rooms_on_level(state.base, _plan.level)
	var parts: Array = [_camera.quarter(), _plan.level, TranslationServer.get_locale()]
	for room: RoomState in rooms:
		parts.append_array([room.id, room.origin, room.rotated, room.is_built()])
	if hash(parts) == _signature:
		return
	_signature = hash(parts)
	_rebuild(state, rooms)


func _rebuild(state: GameState, rooms: Array[RoomState]) -> void:
	for child: Node in get_children():
		child.queue_free()
	for room: RoomState in rooms:
		var def: RoomDef = state.room_defs.get(room.def_id)
		if def != null and room.is_built() and room.def_id != StartingBase.CORRIDOR_DEF:
			add_child(_label(BaseRules.footprint(room, def), def))


## The words painted for [param def]: one short word where its name is long.
static func floor_name(def: RoomDef) -> String:
	var key: StringName = SHORT.get(def.id, def.name_key)
	return TranslationServer.translate(key).to_upper()


func _label(cells: Rect2i, def: RoomDef) -> Label3D:
	var turned: bool = _camera.quarter() % 2 == 1
	var floor_m: Vector2 = Vector2(cells.size) * BaseKit.CELL_M
	if turned:
		floor_m = Vector2(floor_m.y, floor_m.x)
	floor_m.x *= float(NARROW[def.id]) if NARROW.has(def.id) else 1.0
	var text: String = best_lines(floor_name(def), floor_m)
	var down: float = DOWN.get(def.id, DOWN_ELSE)
	var label: Label3D = Label3D.new()
	label.font = FONT
	label.font_size = FONT_PX
	label.outline_size = 0
	label.modulate = PAINT
	label.line_spacing = -FONT_PX * 0.45
	label.text = text
	label.pixel_size = scale_of(text, floor_m)
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var yaw: Basis = Basis(Vector3.UP, -PI * 0.5 * _camera.quarter())
	var middle: Vector2 = Vector2(cells.position) + Vector2(cells.size - Vector2i.ONE) * 0.5
	var centre: Vector3 = Vector3(middle.x, 0.0, middle.y) * BaseKit.CELL_M
	label.basis = yaw * Basis(Vector3.RIGHT, -PI * 0.5)
	label.position = centre + yaw * Vector3(0, 0, floor_m.y * down) + Vector3.UP * LIFT
	return label


## [param words] on one line, or split at a space when that gives larger letters on a floor of
## [param floor_m] metres (along, across).
static func best_lines(words: String, floor_m: Vector2) -> String:
	var best: String = words
	for cut: int in words.length():
		if words[cut] != " ":
			continue
		var split: String = words.left(cut) + "\n" + words.substr(cut + 1)
		if scale_of(split, floor_m) > scale_of(best, floor_m) * 1.15:
			best = split
	return best


## Metres per font pixel for [param text] to fit a floor of [param floor_m] metres.
static func scale_of(text: String, floor_m: Vector2) -> float:
	var lines: PackedStringArray = text.split("\n")
	var width: float = 1.0
	for line: String in lines:
		width = maxf(width, FONT.get_string_size(line, 0, -1, FONT_PX).x)
	var tall: float = minf(MOST_LINE_M * lines.size(), floor_m.y * ACROSS)
	return minf(floor_m.x * ALONG / width, tall / (lines.size() * FONT_PX * 0.95))
