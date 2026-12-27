class_name LabBench
extends Button
## One research building at the bottom left (interface-reference.md section 9, lab_benches): a paper
## card with the building and its staff of the right field ("2/4 SCI."), the current project with
## a progress bar, its queue as small symbols and its research points an hour now; a project
## that stands still says why ("Paused · staff resting"); an idle bench asks for a project beside
## a lit amber lamp. A press makes it the target bench for START and ADD TO QUEUE (amber edge).
## Bible: docs/content/interface-reference.md section 9

## The bench was pressed.
signal picked(room_id: StringName)

const WIDTH: float = 290.0
const HEIGHT: float = 132.0
const CHIP: float = 20.0
const _QUIET: Color = Color8(92, 82, 60)
const _AMBER: Color = Color8(160, 82, 6)

## The room (research building) shown.
var room_id: StringName = &""
## Whether this is the target bench.
var target: bool = false:
	set(value):
		target = value
		queue_redraw()

var _name: String = ""
var _staff: String = ""
var _rate: String = ""
var _stopped: bool = false
var _project: String = ""
var _paused: String = ""
var _progress: float = 0.0
var _idle_key: StringName = &"LAB_IDLE_PICK"
var _icon: StringName = &"lab"
var _chips: Array[StringName] = []


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	focus_mode = Control.FOCUS_ALL
	flat = true
	for box: StringName in [&"normal", &"hover", &"pressed", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	pressed.connect(func() -> void: picked.emit(room_id))
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## Shows [param room]'s bench in [param state].
func show_room(state: GameState, room: RoomState) -> void:
	room_id = room.id
	name = String(room.id)
	_name = LabText.bench_name(state, room)
	_staff = LabText.staff_line(state, room)
	_stopped = not LabText.off_reason(state, room).is_empty()
	_rate = LabText.rate_short(ResearchSpeed.points_per_hour(state, room))
	var def: RoomDef = state.room_defs.get(room.def_id)
	_icon = LabText.icon_of(&"" if def == null else def.research_discipline)
	_show_bench(state)
	var paused: String = LabPauseText.short(ResearchPause.of_bench(state, room.id))
	_paused = "" if paused.is_empty() else "%s · %s" % [tr(&"LAB_PAUSED_KEY").capitalize(), paused]


## Shows the permit desk of [param state]: no building and no staff, so it never stands still.
func show_permits(state: GameState) -> void:
	room_id = ResearchRules.PERMIT_DESK
	name = String(room_id)
	_name = LabText.discipline_name(ResearchDef.PERMITS)
	_staff = tr(&"LAB_PERMITS_NO_STAFF")
	_idle_key = &"LAB_PERMITS_IDLE"
	_icon = LabText.icon_of(ResearchDef.PERMITS)
	_show_bench(state)


# The project, progress and queue of this card's bench.
func _show_bench(state: GameState) -> void:
	var bench: ResearchBench = state.research.bench_of(room_id)
	var running: bool = bench != null and bench.is_running()
	_project = ResearchText.name_of(state, bench.active) if running else ""
	_progress = ResearchSpeed.progress(state, room_id)
	_chips.clear()
	if bench != null:
		for queued: StringName in bench.queue:
			var queued_def: ResearchDef = state.research_defs.get(queued)
			_chips.append(&"lab" if queued_def == null else LabText.icon_of(queued_def.discipline))
	queue_redraw()


## True when no project runs here.
func is_idle() -> bool:
	return _project.is_empty()


## The building name, staff line and project drawn, for tests.
func texts() -> Array[String]:
	return [_name, _staff, _project]


## "Paused · staff resting" while the project stands still, else "".
func paused_line() -> String:
	return _paused


## "30 pts/h", the research points the building puts out now; "" at the permit desk.
func rate_line() -> String:
	return _rate


## How many queue chips are drawn.
func chip_count() -> int:
	return _chips.size()


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2(3, 3), size - Vector2(10, 12))
	RefPaint.paper(self, rect, Color.TRANSPARENT)
	if target:
		draw_rect(rect.grow(1.0), RefPaint.AMBER, false, 4.0)
	elif has_focus(true) or is_hovered():
		draw_rect(rect.grow(1.0), RefPaint.AMBER_HI, false, 2.0)
	var right: float = rect.end.x - 12.0
	RefIcons.draw(self, _icon, Rect2(14, 14, 22, 22), _QUIET)
	var staff: RefText = RefText.make(
		RefText.LABEL_MEDIUM, 16, Color8(180, 36, 26) if _stopped else _QUIET
	)
	staff.draw(self, Vector2(right, 26), _staff, "rm")
	var title: RefText = RefText.make(RefText.LABEL, 20, RefPaint.INK)
	var words: String = _name
	var room: float = right - 44.0 - staff.width(_staff) - 8.0
	title = RefFit.shrunk(title, words, room, 15)
	title.draw(self, Vector2(44, 26), RefFit.clipped(title, words, room), "lm")
	var rate: RefText = RefText.make(RefText.LABEL, 18, RefPaint.INK)
	rate.draw(self, Vector2(right, 97), _rate, "rm")
	if is_idle():
		_draw_idle(right)
		return
	_draw_project(right)


func _draw_project(right: float) -> void:
	var name_text: RefText = RefText.make(RefText.LABEL_MEDIUM, 20, RefPaint.INK)
	name_text = RefFit.shrunk(name_text, _project, right - 14.0, 15)
	name_text.draw(self, Vector2(14, 54), RefFit.clipped(name_text, _project, right - 14.0), "lm")
	var bar: Rect2 = Rect2(14, 70, right - 14.0, 8)
	draw_rect(bar, Color8(168, 156, 124))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _progress, bar.size.y)), RefPaint.AMBER)
	var line: RefText = RefText.make(RefText.LABEL_MEDIUM, 17, _AMBER)
	if not _paused.is_empty():
		var room: float = right - 24.0 - RefText.make(RefText.LABEL, 18, RefPaint.INK).width(_rate)
		RefFit.shrunk(line, _paused, room, 12).draw(self, Vector2(14, 97), _paused, "lm")
		return
	for index: int in _chips.size():
		var chip: Rect2 = Rect2(14 + index * (CHIP + 10), 87, CHIP, CHIP)
		RefIcons.draw(self, _chips[index], chip, _QUIET)


func _draw_idle(right: float) -> void:
	RefPaint.lamp_on(self, Vector2(25, 72), 8.0, RefPaint.AMBER)
	var words: String = RefText.sentence(tr(_idle_key))
	var style: RefText = RefText.make(RefText.LABEL_MEDIUM, 19, _AMBER)
	RefFit.shrunk(style, words, right - 44.0, 13).draw(self, Vector2(44, 72), words, "lm")
