class_name BoardColumn
extends Control
## One column of the request board (owner, 2026-12-16): a paper header pinned to the cork and
## its [RequestCard]s stacked down it, overlapping more as more are pinned so any number
## fits. A card dropped on it asks to move there.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## A card with [param uid] was dropped here.
signal dropped(uid: int, column_id: StringName)
## A card was clicked.
signal card_pressed(uid: int, column_id: StringName)

## Header height and the widest step between two stacked cards.
const HEADER: float = 56.0
const STEP: float = 160.0

## This column's id (RequestBoardRules.COLUMNS).
var column_id: StringName = &""
## The header's translation key.
var title_key: StringName = &""

var _cards: Array[RequestCard] = []
var _uids: Array[int] = []
var _hint: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


## Pins [param records] of [param state]; [param can_drag] lets the cards be dragged away.
func show_cards(state: GameState, records: Array[RequestRecord], can_drag: bool) -> void:
	var uids: Array[int] = []
	for record: RequestRecord in records:
		uids.append(record.uid)
	if uids != _uids:
		_uids = uids
		_rebuild()
	for i: int in records.size():
		_cards[i].show_record(state, records[i])
		_cards[i].draggable = can_drag and not _cards[i].is_order()
	_stack()


## Shows [param text] under the cards (the filed count of CLOSED), or nothing.
func set_hint(text: String) -> void:
	_hint = text
	queue_redraw()


## The cards pinned, top to bottom.
func get_cards() -> Array[RequestCard]:
	return _cards.duplicate()


## True when [param data] is a dragged request card (its cards forward drops here too).
func accepts(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var dict: Dictionary = data
	return SaveFields.is_tick(dict.get(RequestCard.DRAG_KEY))


## Takes a dropped card's [param data]: emits [signal dropped].
func take(data: Variant) -> void:
	if not accepts(data):
		return
	var dict: Dictionary = data
	dropped.emit(SaveFields.read_int(dict[RequestCard.DRAG_KEY]), column_id)


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return accepts(data)


func _drop_data(_at: Vector2, data: Variant) -> void:
	take(data)


func _rebuild() -> void:
	for card: RequestCard in _cards:
		card.queue_free()
	_cards.clear()
	for uid: int in _uids:
		var card := RequestCard.new()
		card.pressed.connect(func() -> void: card_pressed.emit(uid, column_id))
		add_child(card)
		_cards.append(card)


func _stack() -> void:
	var room: float = size.y - HEADER - RequestCard.SIZE.y - 40.0
	var step: float = STEP
	if _cards.size() > 1:
		step = minf(STEP, room / float(_cards.size() - 1))
	var x: float = (size.x - RequestCard.SIZE.x) * 0.5
	for i: int in _cards.size():
		_cards[i].position = Vector2(x, HEADER + 16.0 + i * step)
	queue_redraw()


func _draw() -> void:
	var tag: Rect2 = Rect2(size.x * 0.5 - 100, 0, 200, 40)
	DeskPaint.sheet(self, tag)
	RefText.make(RefText.LABEL, 22, DeskPaint.INK, 3.0).draw(
		self, tag.get_center() + Vector2(0, 2), tr(title_key), "mm"
	)
	draw_circle(tag.position + Vector2(tag.size.x * 0.5, 6), 5.0, Color8(40, 70, 140))
	if _cards.is_empty():
		var empty: Rect2 = Rect2(Vector2(14, HEADER + 16), Vector2(size.x - 28, 150))
		_dashed(empty)
	if not _hint.is_empty():
		var slip: Rect2 = Rect2(size.x * 0.5 - 110, size.y - 44, 220, 34)
		DeskPaint.sheet(self, slip, Color8(236, 222, 120))
		RefText.make(RefText.LABEL, 18, DeskPaint.INK, 2.0).draw(
			self, slip.get_center() + Vector2(0, 2), _hint, "mm"
		)


func _dashed(rect: Rect2) -> void:
	var ink: Color = Color(1, 1, 1, 0.35)
	var corners: PackedVector2Array = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	]
	for i: int in corners.size():
		draw_dashed_line(corners[i], corners[(i + 1) % corners.size()], ink, 2.0, 10.0)
