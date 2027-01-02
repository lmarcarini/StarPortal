class_name StaffCard
extends Control
## The chosen person's card in the STAFF mode (owner request, 2027-01-02): a sheet of paper over
## the tray's tabs with the face, the name, the role and its skill, any injury, the room, what
## they are doing now, where they do better and their pay. It follows the choice, from the tray or
## from a figure in the base; the key in its corner lets go of it. While a face is dragged it
## hides, so that no room is covered. Reads the state only.
## Bible: docs/content/interface-reference.md section 8

## The key in the corner was pressed: nobody is chosen any more.
signal closed

const WIDTH: float = 336.0
const PAD: float = 18.0
const FACE: float = 78.0
## Pixels between the card and the tabs under it.
const GAP: float = 14.0
const _ROWS_TOP: float = 118.0
const _ROW_H: float = 25.0
const _KEY: float = 32.0
const _NAME_PX: int = 27
const _LEAST_NAME_PX: int = 18
const _LEAST_ROW_PX: int = 14

var close_key: RefKey = RefKey.new()

var _layer: StaffLayer = null
var _tab: Control = null
var _modes: Control = null
var _person: PersonState = null
var _rows: Array[String] = []


func _init() -> void:
	name = &"StaffCard"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 1
	visible = false
	close_key.name = "CloseKey"
	close_key.skin = RefKey.Finish.DISC
	close_key.icon_id = &"close"
	close_key.size = Vector2(_KEY, _KEY)
	close_key.position = Vector2(WIDTH - _KEY - 10.0, 10.0)
	close_key.pressed.connect(closed.emit)
	add_child(close_key)


func _ready() -> void:
	close_key.set_help(&"STAFF_CARD_CLOSE")


## Shows the person chosen on [param layer] while [param tab] (the STAFF tray) shows, over
## [param modes] (the tray's tabs).
func bind(layer: StaffLayer, tab: Control, modes: Control) -> void:
	_layer = layer
	_tab = tab
	_modes = modes


func _process(_delta: float) -> void:
	refresh()


## Rereads the chosen person, and stands over the tabs.
func refresh() -> void:
	var simulation: Simulation = SimClock.simulation
	var person: PersonState = null
	if simulation != null and _is_wanted():
		person = simulation.state.staff.find_person(_layer.selected())
	visible = person != null
	if person == null:
		_person = null
		return
	var rows: Array[String] = PersonCardText.summary(simulation.state, person)
	size = Vector2(WIDTH, _ROWS_TOP + _ROW_H * rows.size() + 12.0)
	position = Vector2(_modes.position.x - 10.0, _modes.position.y - GAP - size.y)
	if person != _person or rows != _rows:
		_person = person
		_rows = rows
		queue_redraw()


## The person shown now, or &"".
func shown_person() -> StringName:
	return _person.id if visible and _person != null else &""


## The lines under the face.
func get_rows() -> Array[String]:
	return _rows


## Where the card ends on the right, or 0 while there is none: the room card stands clear of it.
func right_edge() -> float:
	return get_rect().end.x if visible else 0.0


func _is_wanted() -> bool:
	if _layer == null or not _tab.is_visible_in_tree():
		return false
	return not get_viewport().gui_is_dragging()


func _draw() -> void:
	if _person == null:
		return
	RefPaint.paper(self, Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0))
	FaceTile.draw_face(self, Rect2(PAD, PAD, FACE, FACE), _person)
	var x: float = PAD + FACE + 14.0
	var title: RefText = RefText.make(RefText.LABEL, _NAME_PX, RefPaint.INK)
	var room: float = WIDTH - x - _KEY - 16.0
	title = RefFit.shrunk(title, _person.name, room, _LEAST_NAME_PX)
	title.draw(self, Vector2(x, 32), RefFit.clipped(title, _person.name, room), "lm")
	var role: RefText = RefText.make(RefText.LABEL, 20, CandidateLook.ink_of(_person.role))
	role.draw(self, Vector2(x, 59), PersonnelText.role_name(_person.role), "lm")
	SkillMarks.draw(self, Vector2(x + 1.0, 84), _person.skill, 8.0, DeskPaint.INK)
	draw_line(Vector2(PAD, 108), Vector2(WIDTH - PAD, 108), Color(RefPaint.INK, 0.25), 1.0)
	var hurt: bool = TeamHealth.shows_injury(SimClock.simulation.state, _person)
	for k: int in _rows.size():
		_draw_row(k, DeskPaint.INK_RED if hurt and k == 0 else RefPaint.INK)


func _draw_row(index: int, ink: Color) -> void:
	var room: float = WIDTH - PAD * 2.0
	var style: RefText = RefText.make(RefText.LABEL_MEDIUM, 19, ink)
	style = RefFit.shrunk(style, _rows[index], room, _LEAST_ROW_PX)
	var spot := Vector2(PAD, _ROWS_TOP + _ROW_H * (index + 0.5))
	style.draw(self, spot, RefFit.clipped(style, _rows[index], room), "lm")
