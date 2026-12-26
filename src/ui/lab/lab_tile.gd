class_name LabTile
extends Button
## One project on the Lab board (interface-reference.md section 9, lab_board): a paper card held by
## a pin, with the discipline's symbol on a bronze disc inside a progress ring, the name and one
## status line (Done, time and cost, progress, Queued n, stopped). A done card is greyer and
## stamped with a tick; a NEW one has a red tag; the selected one an amber edge. A click or focus
## emits [signal chosen]; (A) or Enter emits [signal activated].
## Bible: docs/content/interface-reference.md section 9

## The tile was clicked or took focus.
signal chosen(project_id: StringName)
## (A) or Enter on the tile.
signal activated(project_id: StringName)

const DISC_R: float = 23.0
## Where a thread leaves the card and where one arrives, each under a pin.
const OUT: Vector2 = Vector2(260, 39)
const IN: Vector2 = Vector2(8, 39)
const _GREEN: Color = Color8(52, 112, 56)
const _AMBER: Color = Color8(168, 88, 8)
const _RED: Color = Color8(190, 40, 30)
const STATUS_INK: Dictionary[LabText.Status, Color] = {
	LabText.Status.DONE: _GREEN,
	LabText.Status.RUNNING: _AMBER,
	LabText.Status.QUEUED: _AMBER,
	LabText.Status.NEW: Color8(92, 82, 60),
	LabText.Status.OPEN: Color8(92, 82, 60),
	LabText.Status.STRANDED: _RED,
	LabText.Status.PAUSED: _AMBER,
}

## The project shown.
var project_id: StringName = &""
## Whether this is the selected project.
var selected: bool = false:
	set(value):
		selected = value
		queue_redraw()

var _name: String = ""
var _line: String = ""
var _icon: StringName = &"lab"
var _status: LabText.Status = LabText.Status.OPEN
var _progress: float = 0.0


func _init() -> void:
	custom_minimum_size = LabLayout.TILE
	size = LabLayout.TILE
	focus_mode = Control.FOCUS_ALL
	flat = true
	for box: StringName in [&"normal", &"hover", &"pressed", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	pressed.connect(func() -> void: chosen.emit(project_id))
	focus_entered.connect(func() -> void: chosen.emit(project_id))
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## Shows [param def] as it stands in [param state].
func show_project(state: GameState, def: ResearchDef) -> void:
	project_id = def.id
	name = String(def.id)
	_name = TranslationServer.translate(def.name_key)
	_line = LabText.status_line(state, def)
	_icon = LabText.icon_of(def.discipline)
	_status = LabText.status(state, def)
	_progress = LabText.percent_done(state, def) / 100.0
	if _status == LabText.Status.DONE:
		_progress = 1.0
	queue_redraw()


## The status shown.
func get_status() -> LabText.Status:
	return _status


## The name and status line drawn, for tests.
func texts() -> Array[String]:
	return [_name, _line]


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept"):
		activated.emit(project_id)
		accept_event()


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	var done: bool = _status == LabText.Status.DONE
	RefPaint.paper(self, rect, Color.TRANSPARENT)
	if done:
		draw_rect(rect, Color8(120, 112, 88, 92))
	if selected:
		draw_rect(rect.grow(1.0), RefPaint.AMBER, false, 4.0)
	elif is_hovered() or has_focus(true):
		draw_rect(rect.grow(1.0), RefPaint.AMBER_HI, false, 2.0)
	_draw_disc()
	var room: float = size.x - 70.0 - (44.0 if done else 14.0)
	_draw_name(room)
	var ink: Color = STATUS_INK[_status]
	var small: RefText = RefText.make(RefText.LABEL_MEDIUM, 17, ink)
	small = RefFit.shrunk(small, _line, room, 13)
	small.draw(self, Vector2(70, 60), RefFit.clipped(small, _line, room), "lm")
	if done:
		RefIcons.draw(self, &"check", Rect2(size.x - 36, 26, 24, 24), _GREEN)
	LabCork.pin(self, Vector2(size.x * 0.5, 4), _RED if not done else Color8(70, 110, 84))
	if _status == LabText.Status.NEW:
		_draw_tag()


## The name, on one line, or on two smaller ones.
func _draw_name(room: float) -> void:
	var style: RefText = RefText.make(RefText.LABEL, 22, RefPaint.INK)
	if style.width(_name) > room:
		style = RefText.make(RefText.LABEL, 18, RefPaint.INK)
	var lines: PackedStringArray = RefFit.wrapped(style, _name, room, 2)
	for k: int in lines.size():
		var y: float = 31.0 + (k - (lines.size() - 1) * 0.5) * (style.size - 1.0)
		style.draw(self, Vector2(70, y), lines[k], "lm")


func _draw_disc() -> void:
	var centre: Vector2 = Vector2(38, size.y * 0.5 + 2.0)
	RingPaint.disc(self, centre, DISC_R - 3.0)
	if _progress > 0.0 and _status != LabText.Status.DONE:
		draw_arc(centre, DISC_R + 1.0, 0.0, TAU, 40, Color8(168, 156, 124), 4.0, true)
		var to: float = -PI * 0.5 + TAU * _progress
		draw_arc(centre, DISC_R + 1.0, -PI * 0.5, to, 40, RefPaint.AMBER, 5.0, true)
	var side: Vector2 = Vector2(21, 21)
	RefIcons.draw(self, _icon, Rect2(centre - side * 0.5, side), RefPaint.TEXT)


func _draw_tag() -> void:
	var words: String = tr(&"LAB_NEW")
	var style: RefText = RefText.make(RefText.LABEL, 16, RefPaint.PAPER)
	var tag: Rect2 = Rect2(
		size.x - style.width(words) - 22.0, -7.0, style.width(words) + 16.0, 22.0
	)
	draw_rect(tag, _RED)
	style.draw(self, tag.get_center() + Vector2(0, 1), words, "mm")
