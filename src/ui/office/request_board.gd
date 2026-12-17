class_name RequestBoard
extends Control
## The request board (owner, 2026-12-16): a cork board in a wooden frame laid over the desk,
## with three columns, ACCEPTED, IN PROGRESS and CLOSED ([RequestBoardRules]). A card moves
## from ACCEPTED to IN PROGRESS when clicked or dragged there, and back when dragged back;
## issued orders start in progress and stay there. CLOSED pins the newest two and files the
## rest in the log. Offers are answered in the call, never here. Moving a card goes out as
## [signal moved] with its command.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## The player moved a card: [param command] to submit.
signal moved(command: Command)
## The player went back to the desk.
signal closed

## Frame width around the cork, the top band for the key, and the gap between columns.
const FRAME: float = 18.0
const TOP: float = 84.0
const GAP: float = 20.0
## Header keys of the columns.
const TITLES: Dictionary[StringName, StringName] = {
	RequestBoardRules.ACCEPTED: &"DESK_BOARD_ACCEPTED",
	RequestBoardRules.IN_PROGRESS: &"DESK_BOARD_IN_PROGRESS",
	RequestBoardRules.CLOSED: &"DESK_BOARD_CLOSED",
}

var desk_key := RefKey.new()
var columns: Dictionary[StringName, BoardColumn] = {}

var _state: GameState = null


func _init() -> void:
	name = &"RequestBoard"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	desk_key.name = "BoardDesk"
	desk_key.label = "DESK_BACK"
	desk_key.label_size = 20
	desk_key.position = Vector2(20, 16)
	desk_key.size = Vector2(150, 48)
	desk_key.pressed.connect(close)
	add_child(desk_key)
	for id: StringName in RequestBoardRules.COLUMNS:
		var column := BoardColumn.new()
		column.name = "Column_" + String(id)
		column.column_id = id
		column.title_key = TITLES[id]
		column.dropped.connect(_on_dropped)
		column.card_pressed.connect(_on_card_pressed)
		add_child(column)
		columns[id] = column
	resized.connect(_layout)


## Opens the board on [param state].
func open(state: GameState) -> void:
	visible = true
	show_state(state)
	desk_key.grab_focus.call_deferred()


## Closes the board.
func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


## Re-pins every column from [param state].
func show_state(state: GameState) -> void:
	_state = state
	_layout()
	for id: StringName in RequestBoardRules.COLUMNS:
		var can_drag: bool = id != RequestBoardRules.CLOSED
		columns[id].show_cards(state, RequestBoardRules.pinned(state, id), can_drag)
	var filed: int = RequestBoardRules.filed(state)
	var hint: String = "" if filed == 0 else tr(&"DESK_BOARD_FILED").format({"n": filed})
	columns[RequestBoardRules.CLOSED].set_hint(hint)


func _on_dropped(uid: int, column_id: StringName) -> void:
	_move(uid, column_id)


func _on_card_pressed(uid: int, column_id: StringName) -> void:
	if column_id == RequestBoardRules.ACCEPTED:
		_move(uid, RequestBoardRules.IN_PROGRESS)


func _move(uid: int, column_id: StringName) -> void:
	if _state == null:
		return
	var record: RequestRecord = RequestRules.find(_state, uid)
	if record == null:
		return
	var command: Command = RequestBoardRules.move(_state, record, column_id)
	if command != null:
		moved.emit(command)


func _layout() -> void:
	var cork: Rect2 = _cork()
	var count: int = RequestBoardRules.COLUMNS.size()
	var width: float = (cork.size.x - GAP * (count + 1)) / count
	for i: int in count:
		var column: BoardColumn = columns[RequestBoardRules.COLUMNS[i]]
		column.position = cork.position + Vector2(GAP + i * (width + GAP), 16)
		column.size = Vector2(width, cork.size.y - 24)


func _cork() -> Rect2:
	var outer: Rect2 = Rect2(Vector2(0, TOP), Vector2(size.x, size.y - TOP))
	return outer.grow(-FRAME)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	var outer: Rect2 = Rect2(Vector2(0, TOP), Vector2(size.x, size.y - TOP))
	DeskPaint.shadow(self, outer)
	DeskPaint.tiled(self, outer, DeskPaint.WOOD, Color(2.4, 2.1, 1.9))
	var cork: Rect2 = _cork()
	DeskPaint.tiled(self, cork, DeskPaint.CORK, Color(1.05, 1.0, 0.95))
	draw_rect(cork, Color(0, 0, 0, 0.35), false, 3.0)
	RefText.make(RefText.LABEL, 26, DeskPaint.SHEET, 4.0).draw(
		self, Vector2(size.x * 0.5, TOP * 0.5), tr(&"DESK_BOARD_TITLE"), "mm"
	)
