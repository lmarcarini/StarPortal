class_name LabPanel
extends Control
## The sheet of the selected project, on paper at the right (interface-reference.md section 9,
## lab_panel): the icon and name, discipline and tier, one GIVES line per effect, tiles
## for time, cost and staff (and pieces or specimens when it spends them), NEEDS as ticked
## names of its done prerequisites, then START (amber) and ADD TO QUEUE at the foot. While the
## project runs, START is off and reads IN PROGRESS; while it waits in a queue, ADD TO QUEUE
## reads REMOVE FROM QUEUE. A project paid for before (set aside, queued or stranded) shows how
## far it got in place of NEEDS, and START reads CONTINUE once it has some progress. A project that
## asks the player to do something first says what and how far it is under FIRST, with both keys
## off until it is done. Above the
## keys: a refusal, else why the running project stands still (START then reads PAUSED), else
## which project START would set aside. Emits only; the view submits the
## commands.
## Bible: docs/content/interface-reference.md section 9

## START (or CONTINUE) was pressed for [param project_id].
signal start_pressed(project_id: StringName)
## ADD TO QUEUE (or REMOVE FROM QUEUE while it waits in one) was pressed for
## [param project_id].
signal queue_pressed(project_id: StringName)

const GIVES_TOP: float = 124.0
const PAD: float = 22.0
const TILE_SIZE: Vector2 = Vector2(94, 66)
const BUTTON_SIZE: Vector2 = Vector2(296, 54)
const _QUIET: Color = Color8(92, 82, 60)
const _RED: Color = Color8(180, 36, 26)
const _AMBER: Color = Color8(160, 82, 6)

var start_key: RefKey = RefKey.new()
var queue_key: RefKey = RefKey.new()

var _def: ResearchDef = null
var _gives: Array[String] = []
var _tiles: Array[Array] = []
var _needs: Array[String] = []
var _notice: String = ""
var _paid: String = ""
var _sets_aside: String = ""
var _paused: String = ""
var _task: String = ""
var _task_count: String = ""


func _init() -> void:
	name = &"LabPanel"
	mouse_filter = Control.MOUSE_FILTER_PASS
	start_key.name = "Start"
	start_key.label_size = 26
	start_key.style = RefPaint.KeyStyle.AMBER
	queue_key.name = "Queue"
	queue_key.label = "LAB_ADD_TO_QUEUE"
	queue_key.label_size = 20
	for key: RefKey in [start_key, queue_key]:
		key.skin = RefKey.Finish.PAPER
		key.size = BUTTON_SIZE
		add_child(key)
	start_key.pressed.connect(func() -> void: start_pressed.emit(get_project()))
	queue_key.pressed.connect(func() -> void: queue_pressed.emit(get_project()))
	resized.connect(_layout)


## Shows [param def] as it stands in [param state] (null: nothing selected); START would use the
## bench of [param room_id].
func show_project(state: GameState, def: ResearchDef, room_id: StringName) -> void:
	if def != _def:
		_notice = ""
	_def = def
	_gives.clear()
	_tiles.clear()
	if def != null:
		_gives = LabText.gives(def)
		_tiles = LabText.needs_tiles(def)
	_needs.clear()
	if def != null:
		for need: StringName in def.needs:
			_needs.append(ResearchText.name_of(state, need))
	_show_keys(state)
	_sets_aside = _set_aside_line(state, room_id)
	fit()


## Shows [param text] above the keys ("" clears it).
func show_notice(text: String) -> void:
	_notice = text
	fit()


## The project shown, or &"".
func get_project() -> StringName:
	return &"" if _def == null else _def.id


## The GIVES lines, for tests.
func gives_lines() -> Array[String]:
	return _gives


## "62% DONE · ALREADY PAID" for a project paid for that no bench runs, else "" (for tests).
func paid_line() -> String:
	return _paid


## "Sets aside Gate calibration, which keeps its progress." when START would, else "".
func set_aside_line() -> String:
	return _sets_aside


## "Paused: the staff are resting. ..." while the project runs but stands still, else "".
func paused_line() -> String:
	return _paused


## What the player must do before the project can start, or "".
func task_line() -> String:
	return _task


## The notice shown, for tests.
func get_notice() -> String:
	return _notice


func _show_keys(state: GameState) -> void:
	start_key.visible = _def != null
	queue_key.visible = _def != null
	_paid = ""
	_paused = "" if _def == null else LabPauseText.why(state, _def)
	_task = "" if _def == null else LabText.task(state, _def)
	if _def == null:
		return
	_task_count = LabText.task_count(state, _def)
	var running: bool = not ResearchRules.running_at(state, _def.id).is_empty()
	var done: bool = state.research.is_done(_def.id)
	var pct: int = LabText.percent_done(state, _def)
	start_key.label = "LAB_START" if pct == 0 else "LAB_CONTINUE"
	if running:
		start_key.label = "LAB_RUNNING" if _paused.is_empty() else "LAB_PAUSED_KEY"
	start_key.label_size = 22 if running else 26
	start_key.style = RefPaint.KeyStyle.STEEL if running else RefPaint.KeyStyle.AMBER
	start_key.disabled = done or running or not _task.is_empty()
	var queued: bool = not state.research.room_queuing(_def.id).is_empty()
	queue_key.label = "LAB_REMOVE_FROM_QUEUE" if queued else "LAB_ADD_TO_QUEUE"
	queue_key.disabled = done or running or (not queued and not _task.is_empty())
	if running or done or not ResearchRules.is_paid_for(state, _def.id):
		return
	if not _def.is_permit():
		_paid = tr("LAB_PAID").format({"pct": pct})
	elif pct > 0:
		_paid = tr("LAB_PERMIT_PART").format({"pct": pct})


func _set_aside_line(state: GameState, room_id: StringName) -> String:
	var bench: ResearchBench = state.research.bench_of(room_id)
	if bench == null or not bench.is_running() or start_key.disabled:
		return ""
	return tr("LAB_SETS_ASIDE").format({"name": ResearchText.name_of(state, bench.active)})


func _layout() -> void:
	var x: float = (size.x - BUTTON_SIZE.x) * 0.5
	queue_key.position = Vector2(x, size.y - BUTTON_SIZE.y - 18)
	start_key.position = Vector2(x, queue_key.position.y - BUTTON_SIZE.y - 10)


func _draw() -> void:
	if _def == null:
		return
	RefPaint.paper(self, Rect2(Vector2.ZERO, size), Color.TRANSPARENT)
	LabCork.pin(self, Vector2(size.x * 0.5, 6), Color8(190, 40, 30))
	var disc: Vector2 = Vector2(PAD + 22.0, 54)
	RingPaint.disc(self, disc, 23.0)
	var side: Vector2 = Vector2(24, 24)
	RefIcons.draw(
		self, LabText.icon_of(_def.discipline), Rect2(disc - side * 0.5, side), RefPaint.TEXT
	)
	var left: float = PAD + 56.0
	var title: RefText = RefText.make(RefText.LABEL, 27, RefPaint.INK)
	var rows: PackedStringArray = RefFit.wrapped(title, tr(_def.name_key), size.x - left - 12.0, 2)
	for k: int in rows.size():
		var y: float = 46.0 + (k - (rows.size() - 1) * 0.5) * 27.0
		title.draw(self, Vector2(left, y), rows[k], "lm")
	var dim: RefText = RefText.make(RefText.LABEL_MEDIUM, 17, _QUIET)
	var under: float = 74.0 if rows.size() == 1 else 88.0
	dim.draw(self, Vector2(left, under), LabText.discipline_line(_def).capitalize(), "lm")
	draw_line(Vector2(PAD, 108), Vector2(size.x - PAD, 108), Color(_QUIET, 0.5), 1.0)
	var bottom: float = _draw_tiles(_draw_gives(dim) + 16.0)
	if _paid.is_empty():
		_draw_task(_draw_needs(bottom + 20.0, dim), dim)
	else:
		dim.draw(self, Vector2(PAD, bottom + 16.0), RefText.sentence(_paid), "lm")
	_draw_message()


## Makes the sheet as tall as what is on it needs, and no taller than its region. Its foot stays on
## the region's, so the keys never move under the pointer (owner playtest 2026-12-27).
func fit() -> void:
	var region: Rect2 = LabLayout.REGIONS[&"lab_panel"]
	if _def != null:
		size.y = minf(content_height(), region.size.y)
		position.y = region.end.y - size.y
	_layout()
	queue_redraw()


## How tall the sheet is for the project shown: what it says, the message and the keys.
func content_height() -> float:
	var text: RefText = RefText.make(RefText.LABEL_MEDIUM, 20, RefPaint.INK)
	var y: float = GIVES_TOP + 32.0
	for line: String in _gives:
		y += 25.0 * LabPanel.wrap(text, line, size.x - PAD * 2.0 - 20.0).size() + 8.0
	y += ceilf(_tiles.size() / 3.0) * (TILE_SIZE.y + 8.0) + 20.0
	if not _needs.is_empty() and _paid.is_empty():
		y += 42.0 + 27.0 * _needs.size()
	if not _task.is_empty():
		y += 40.0 + 25.0 * LabPanel.wrap(text, _task, size.x - PAD * 2.0 - 50.0).size()
	var words: RefText = RefText.make(RefText.LABEL_MEDIUM, 18, _QUIET)
	y += 21.0 * LabPanel.wrap(words, _message(), size.x - PAD * 2.0).size()
	return y + 40.0 + BUTTON_SIZE.y * 2.0 + 28.0


## The refusal, else why the project stands still, else the project START would set aside.
func _message() -> String:
	if not _notice.is_empty():
		return _notice
	return _sets_aside if _paused.is_empty() else _paused


## The message above the keys: a refusal in red, a standstill in amber.
func _draw_message() -> void:
	var ink: Color = _QUIET if _paused.is_empty() else _AMBER
	if not _notice.is_empty():
		ink = _RED
	var style: RefText = RefText.make(RefText.LABEL_MEDIUM, 18, ink)
	var rows: Array[String] = LabPanel.wrap(style, _message(), size.x - PAD * 2.0)
	for index: int in rows.size():
		var y: float = start_key.position.y - 20 - 21 * (rows.size() - 1 - index)
		style.draw(self, Vector2(size.x * 0.5, y), rows[index], "mm")


func _draw_gives(dim: RefText) -> float:
	dim.draw(self, Vector2(PAD, GIVES_TOP), tr(&"LAB_GIVES").capitalize(), "lm")
	var text: RefText = RefText.make(RefText.LABEL_MEDIUM, 20, RefPaint.INK)
	var y: float = GIVES_TOP + 30.0
	for line: String in _gives:
		draw_circle(Vector2(PAD + 5.0, y), 4.0, Color8(190, 40, 30), true, -1.0, true)
		for row: String in LabPanel.wrap(text, line, size.x - PAD * 2.0 - 20.0):
			text.draw(self, Vector2(PAD + 20.0, y), row, "lm")
			y += 25.0
		y += 8.0
	return y - 14.0


## [param line] broken at spaces into rows no wider than [param width] in [param style].
static func wrap(style: RefText, line: String, width: float) -> Array[String]:
	var rows: Array[String] = []
	var row: String = ""
	for word: String in line.split(" ", false):
		var next: String = word if row.is_empty() else row + " " + word
		if style.width(next) > width and not row.is_empty():
			rows.append(row)
			next = word
		row = next
	if not row.is_empty():
		rows.append(row)
	return rows


func _draw_tiles(top: float) -> float:
	var per_row: int = 3
	var gap: float = (size.x - PAD * 2.0 - per_row * TILE_SIZE.x) / (per_row - 1)
	var ink: RefText = RefText.make(RefText.LABEL, 20, RefPaint.INK)
	for index: int in _tiles.size():
		var at: Vector2 = Vector2(
			PAD + (index % per_row) * (TILE_SIZE.x + gap),
			top + (index / per_row) * (TILE_SIZE.y + 8)
		)
		var rect: Rect2 = Rect2(at, TILE_SIZE)
		draw_rect(rect, Color8(120, 100, 62, 44))
		var icon: StringName = _tiles[index][0]
		RefIcons.draw(
			self, icon, Rect2(rect.get_center() + Vector2(-11, -26), Vector2(22, 22)), _QUIET
		)
		var words: String = str(_tiles[index][1])
		RefFit.shrunk(ink, words, TILE_SIZE.x - 8.0, 13).draw(
			self, rect.get_center() + Vector2(0, 18), words, "mm"
		)
	var rows: int = ceili(_tiles.size() / float(per_row))
	return top + rows * (TILE_SIZE.y + 8)


## What the player must do first, and how far it is.
func _draw_task(top: float, dim: RefText) -> void:
	if _task.is_empty():
		return
	dim.draw(self, Vector2(PAD, top), tr(&"LAB_FIRST").capitalize(), "lm")
	var ink: RefText = RefText.make(RefText.LABEL_MEDIUM, 20, _AMBER)
	RefText.make(RefText.LABEL, 22, RefPaint.INK).draw(
		self, Vector2(size.x - PAD, top + 30), _task_count, "rm"
	)
	var y: float = top + 30.0
	for row: String in LabPanel.wrap(ink, _task, size.x - PAD * 2.0 - 50.0):
		ink.draw(self, Vector2(PAD, y), row, "lm")
		y += 25.0


func _draw_needs(top: float, dim: RefText) -> float:
	if _needs.is_empty():
		return top
	dim.draw(self, Vector2(PAD, top), tr(&"LAB_NEEDS").capitalize(), "lm")
	var ink: RefText = RefText.make(RefText.LABEL_MEDIUM, 20, RefPaint.INK)
	var y: float = top + 28.0
	for need: String in _needs:
		RefIcons.draw(self, &"check", Rect2(PAD, y - 9.0, 18, 18), Color8(52, 112, 56))
		ink.draw(
			self, Vector2(PAD + 26.0, y), RefFit.clipped(ink, need, size.x - PAD * 2.0 - 26.0), "lm"
		)
		y += 27.0
	return y + 14.0
