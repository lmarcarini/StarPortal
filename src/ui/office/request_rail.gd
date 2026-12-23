class_name RequestRail
extends Control
## The request rail across the top of the Office desk (owner, 2026-12-16): the requests in
## progress hang from it as [RequestCard]s, newest first, after the opening orders while
## those hang there too; more than fit overlap. At its right end the small cork board, with
## one note pinned per accepted request not started yet (up to three), opens the full
## [RequestBoard]. A card opens the board too.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Asks to open the request board.
signal board_requested

## Left edge of the cards when the orders memo hangs first, and when it does not.
const AFTER_MEMO: float = 380.0
const START: float = 24.0
## Gap between hanging cards, their top, and the board key's size.
const GAP: float = 16.0
const TOP: float = 34.0
const KEY: Vector2 = Vector2(132, 120)

var board_key := Button.new()

var _cards: Array[RequestCard] = []
var _uids: Array[int] = []
var _waiting: int = 0
var _memo: bool = false


func _init() -> void:
	name = &"RequestRail"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_key.name = "BoardKey"
	board_key.focus_mode = Control.FOCUS_ALL
	board_key.tooltip_text = "DESK_BOARD_HINT"
	board_key.size = KEY
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		board_key.add_theme_stylebox_override(box, StyleBoxEmpty.new())
	board_key.pressed.connect(board_requested.emit)
	board_key.draw.connect(_draw_board_key)
	add_child(board_key)
	resized.connect(_layout)


## Hangs the requests in progress of [param state].
func show_state(state: GameState) -> void:
	var records: Array[RequestRecord] = RequestBoardRules.rail(state)
	var uids: Array[int] = []
	for record: RequestRecord in records:
		uids.append(record.uid)
	if uids != _uids:
		_uids = uids
		_rebuild()
	for i: int in records.size():
		_cards[i].show_record(state, records[i])
	_memo = DeskRules.shows_orders(state)
	_waiting = RequestBoardRules.cards(state, RequestBoardRules.ACCEPTED).size()
	_layout()
	board_key.queue_redraw()


## The cards hanging, left to right.
func get_cards() -> Array[RequestCard]:
	return _cards.duplicate()


func _rebuild() -> void:
	for card: RequestCard in _cards:
		card.queue_free()
	_cards.clear()
	for _uid: int in _uids:
		var card := RequestCard.new()
		card.pressed.connect(board_requested.emit)
		add_child(card)
		_cards.append(card)
	move_child(board_key, -1)


func _layout() -> void:
	board_key.position = Vector2(size.x - KEY.x - 8.0, TOP - 10.0)
	var left: float = AFTER_MEMO if _memo else START
	var room: float = board_key.position.x - GAP - left - RequestCard.SIZE.x
	var step: float = RequestCard.SIZE.x + GAP
	if _cards.size() > 1:
		step = minf(step, room / float(_cards.size() - 1))
	for i: int in _cards.size():
		_cards[i].position = Vector2(left + i * step, TOP)
	queue_redraw()


func _draw() -> void:
	for card: RequestCard in _cards:
		var top: Vector2 = card.position + Vector2(RequestCard.SIZE.x * 0.5, 0)
		draw_line(Vector2(top.x, 12), top, Color8(150, 152, 140), 2.0)
		draw_rect(Rect2(top.x - 12, 6, 24, 12), Color8(150, 152, 140))


func _draw_board_key() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, KEY)
	DeskPaint.shadow(board_key, rect)
	DeskPaint.tiled(board_key, rect, DeskPaint.WOOD, Color(2.4, 2.1, 1.9))
	var cork: Rect2 = rect.grow(-7.0)
	DeskPaint.tiled(board_key, cork, DeskPaint.CORK, Color.WHITE)
	for i: int in mini(_waiting, 3):
		var note: Rect2 = Rect2(
			cork.position + Vector2(10 + i * 34, 10 + (i % 2) * 8), Vector2(34, 40)
		)
		DeskPaint.sheet(board_key, note)
		board_key.draw_circle(note.position + Vector2(17, 4), 3.0, Color8(150, 40, 30))
	var tag: Rect2 = Rect2(cork.position.x + 6, cork.end.y - 34, cork.size.x - 12, 28)
	DeskPaint.sheet(board_key, tag)
	RefText.make(RefText.LABEL, 17, DeskPaint.INK, 2.0).draw(
		board_key, tag.get_center() + Vector2(0, 1), tr(&"DESK_BOARD_KEY"), "mm"
	)
	if board_key.has_focus(true) or board_key.is_hovered():
		RefPaint.outline(board_key, rect.grow(3.0), RefPaint.AMBER_HI, 2.0)
