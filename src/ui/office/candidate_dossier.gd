class_name CandidateDossier
extends Control
## The candidate dossier over the Office desk (owner, 2026-12-16): one large open manila
## folder for the chosen candidate, with a tab clipped along the top for every candidate (a
## click moves between them), and a tray of hand stamps beside it: HIRE files the person
## onto the roster, REJECT sends them away. A stamped file slides away and the next one opens;
## with none left, or on DESK, the dossier closes. The folder holds the photo, name, role,
## skill, preferred work, pay, fee and days left on the list; a refused HIRE (no bed, no
## money) says why in red. Stamps go out as commands; the view never changes state.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## The player stamped [param candidate_id] with [param command]: the view submits it.
signal stamped(command: Command)
## The dossier closed (DESK, or no file left).
signal closed

## The folder, the tabs' row and the stamp tray, relative to the dossier.
const FOLDER: Rect2 = Rect2(20, 66, 1150, 724)
const TAB: Vector2 = Vector2(132, 44)
const STAND: Rect2 = Rect2(1204, 208, 180, 440)

var desk_key: RefKey = DeskBackdrop.back_key("DossierDesk")
var hire_stamp := StampKey.new()
var reject_stamp := StampKey.new()

var _state: GameState = null
var _ids: Array[StringName] = []
var _current: StringName = &""
var _tabs: Array[Button] = []
var _portrait := StaffPortrait.new()
var _refusal: StringName = &""


func _init() -> void:
	name = &"CandidateDossier"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	desk_key.pressed.connect(close)
	hire_stamp.word = &"DESK_STAMP_HIRE"
	hire_stamp.ink = DeskPaint.INK_GREEN
	reject_stamp.word = &"DESK_STAMP_REJECT"
	reject_stamp.ink = DeskPaint.INK_RED
	hire_stamp.pressed.connect(_stamp.bind(true))
	reject_stamp.pressed.connect(_stamp.bind(false))
	for stamp: StampKey in [hire_stamp, reject_stamp]:
		stamp.size = StampPaint.SIZE
		add_child(stamp)
	hire_stamp.position = STAND.position + Vector2(15, 16)
	reject_stamp.position = STAND.position + Vector2(15, 226)
	_portrait.set_portrait_scale(DossierPaint.PHOTO_SCALE)
	_portrait.position = FOLDER.position + DossierPaint.PHOTO_AT
	add_child(_portrait)
	add_child(desk_key)
	add_child(PeopleSwitch.make())


## Opens on [param candidate_id] of [param state].
func open(state: GameState, candidate_id: StringName) -> void:
	visible = true
	_current = candidate_id
	show_state(state)


## Closes the dossier.
func close() -> void:
	visible = false
	closed.emit()


## Rereads the candidates of [param state]; a candidate gone opens the next, none closes.
func show_state(state: GameState) -> void:
	_state = state
	var ids: Array[StringName] = []
	for candidate: CandidateState in state.recruitment.candidates:
		ids.append(candidate.id)
	if ids.is_empty():
		_ids = ids
		if visible:
			close()
		return
	if not ids.has(_current):
		var index: int = clampi(_ids.find(_current), 0, ids.size() - 1)
		_current = ids[index]
	if ids != _ids:
		_ids = ids
		_rebuild_tabs()
	_show_current()


## The candidate whose file is open.
func get_current() -> StringName:
	return _current


## The tab buttons, left to right.
func get_tabs() -> Array[Button]:
	return _tabs.duplicate()


func _rebuild_tabs() -> void:
	for tab: Button in _tabs:
		tab.queue_free()
	_tabs.clear()
	var room: float = FOLDER.end.x - DeskLayout.TABS_X
	var width: float = minf(TAB.x, room / maxf(1.0, _ids.size()))
	for i: int in _ids.size():
		var tab: Button = Button.new()
		tab.flat = true
		tab.self_modulate = Color(1, 1, 1, 0)
		tab.position = Vector2(DeskLayout.TABS_X + i * width, FOLDER.position.y - TAB.y)
		tab.size = Vector2(width - 6, TAB.y)
		tab.pressed.connect(_choose.bind(_ids[i]))
		add_child(tab)
		_tabs.append(tab)


func _choose(candidate_id: StringName) -> void:
	_current = candidate_id
	_show_current()


func _show_current() -> void:
	var candidate: CandidateState = _state.recruitment.find_candidate(_current)
	_portrait.show_record(candidate.id, candidate.appearance)
	_refusal = RecruitmentRules.hire_error(_state, candidate.id)
	hire_stamp.disabled = not _refusal.is_empty()
	hire_stamp.tooltip_text = "" if _refusal.is_empty() else _refusal_text()
	queue_redraw()


func _stamp(hire: bool) -> void:
	if _current.is_empty():
		return
	var command: Command = (
		HireCommand.create(_current) if hire else RejectCandidateCommand.create(_current)
	)
	stamped.emit(command)


func _refusal_text() -> String:
	return tr(StringName("DESK_REFUSED_" + String(_refusal).to_upper()))


func _draw() -> void:
	if _state == null or _current.is_empty():
		return
	_draw_tabs()
	var candidate: CandidateState = _state.recruitment.find_candidate(_current)
	if candidate == null:
		return
	DeskPaint.sheet(self, FOLDER, DeskPaint.MANILA)
	DossierPaint.page(self, FOLDER, _state, candidate)
	if not _refusal.is_empty():
		RefText.make(RefText.LABEL, 22, DeskPaint.INK_RED).draw(
			self, FOLDER.position + Vector2(52, FOLDER.size.y - 48), _refusal_text(), "lm"
		)
	var pads: Array[Rect2] = []
	for stamp: StampKey in [hire_stamp, reject_stamp]:
		pads.append(Rect2(stamp.position + StampPaint.PAD.position, StampPaint.PAD.size))
	StampPaint.tray(self, STAND, pads, [hire_stamp.ink, reject_stamp.ink])


func _draw_tabs() -> void:
	for i: int in _tabs.size():
		var candidate: CandidateState = _state.recruitment.find_candidate(_ids[i])
		var rect: Rect2 = Rect2(_tabs[i].position, _tabs[i].size)
		var lifted: bool = _ids[i] == _current
		if not lifted:
			rect = rect.grow_side(SIDE_TOP, -8.0)
		draw_rect(rect, CandidateLook.color_of(candidate.role))
		DeskPaint.tiled(self, rect, DeskPaint.PLASTIC, Color(1, 1, 1, 0.25))
		var surname: String = candidate.name.get_slice(" ", candidate.name.get_slice_count(" ") - 1)
		(
			RefFit
			. shrunk(
				RefText.make(RefText.LABEL, 17, DeskPaint.INK, 1.0),
				surname.to_upper(),
				rect.size.x - 12.0,
				11
			)
			. draw(self, rect.get_center() + Vector2(0, 1), surname.to_upper(), "mm")
		)
