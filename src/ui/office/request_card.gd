class_name RequestCard
extends Button
## One request as a paper card on the Office's rail and request board (owner, 2026-12-16): a
## letterhead in its party's colour with the party's name, the title on up to two lines, the
## time left, a red ORDER corner on an issued order and a result stamp once closed. On the
## board it lifts when hovered and can be dragged to another column. A card beside it then says
## what to do (RequestText.help).
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Card size on the board and the rail.
const SIZE: Vector2 = Vector2(220, 150)
## Pixels the card lifts when hovered.
const LIFT: float = 8.0
## Side of the ORDER corner; the title wraps clear of it.
const CORNER: float = 58.0
## Drag data key.
const DRAG_KEY: String = "request_uid"

## Uid of the request shown.
var uid: int = -1
## True when the card may be dragged to another column.
var draggable: bool = false
## True when its pin is drawn; the 3D desk has pins of its own.
var has_pin: bool = true

var _party: String = ""
var _accent: Color = DeskPaint.INK_DIM
var _lines: PackedStringArray = []
var _status: String = ""
var _order: bool = false
var _result: RequestRecord.RequestState = RequestRecord.RequestState.ACTIVE
var _hover: bool = false
var _help: HoverCard = null


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	size = SIZE
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	_help = HoverCard.attach(self, "REQUESTS_ACTIVE")
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))


## Shows [param record] of [param state].
func show_record(state: GameState, record: RequestRecord) -> void:
	uid = record.uid
	var def: RequestDef = state.request_defs.get(record.request)
	var faction: FactionDef = null if def == null else state.faction_defs.get(def.faction)
	_party = "" if faction == null else tr(faction.name_key)
	_accent = DeskPaint.INK_DIM if faction == null else faction.accent.darkened(0.25)
	_status = RequestText.status(state, def, record)
	_order = RequestBoardRules.is_order(state, record)
	_result = record.state
	_lines = _wrap(RequestText.title(def, record), 2)
	_help.set_text(RequestText.help(state, def, record))
	queue_redraw()


## True when the card shows an issued order.
func is_order() -> bool:
	return _order


## The title lines drawn.
func get_lines() -> PackedStringArray:
	return _lines


func _get_drag_data(_at: Vector2) -> Variant:
	if not draggable:
		return null
	var ghost := ColorRect.new()
	ghost.color = Color(DeskPaint.SHEET, 0.7)
	ghost.size = SIZE * 0.8
	set_drag_preview(ghost)
	return {DRAG_KEY: uid}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	var column: BoardColumn = get_parent() as BoardColumn
	return column != null and column.accepts(data)


func _drop_data(_at: Vector2, data: Variant) -> void:
	(get_parent() as BoardColumn).take(data)


func _set_hover(on: bool) -> void:
	_hover = on
	z_index = 10 if on else 0
	queue_redraw()


func _wrap(text: String, max_lines: int) -> PackedStringArray:
	var face: RefText = RefText.make(RefText.LABEL, 22, DeskPaint.INK, 1.0)
	var room: float = SIZE.x - 28.0
	if _order and _result == RequestRecord.RequestState.ACTIVE:
		room -= CORNER - 12.0
	return RefFit.wrapped(face, text.to_upper(), room, max_lines)


func _draw() -> void:
	var lift: float = -LIFT if _hover else 0.0
	var rect: Rect2 = Rect2(Vector2(0, lift), size)
	DeskPaint.sheet(self, rect)
	var head: Rect2 = Rect2(rect.position, Vector2(size.x, 30))
	draw_rect(head, _accent)
	DeskPaint.tiled(self, head, DeskPaint.PAPER, Color(1, 1, 1, 0.18))
	RefText.make(RefText.LABEL, 15, DeskPaint.SHEET, 2.0).draw(
		self, head.position + Vector2(12, 16), _party.to_upper(), "lm"
	)
	var title: RefText = RefText.make(RefText.LABEL, 22, DeskPaint.INK, 1.0)
	for i: int in _lines.size():
		title.draw(self, rect.position + Vector2(12, 52 + i * 24), _lines[i], "lm")
	if _result == RequestRecord.RequestState.ACTIVE:
		RefText.make(RefText.MONO, 14, DeskPaint.INK_DIM).draw(
			self, rect.position + Vector2(12, size.y - 18), _status, "lm"
		)
	if has_pin:
		draw_circle(rect.position + Vector2(size.x * 0.5, 6), 5.0, Color8(150, 40, 30))
	if _order and _result == RequestRecord.RequestState.ACTIVE:
		_draw_order_corner(rect)
	if _result != RequestRecord.RequestState.ACTIVE:
		_draw_result(rect)
	if has_focus(true) or _hover:
		RefPaint.outline(self, rect.grow(3.0), RefPaint.AMBER_HI, 2.0)


func _draw_order_corner(rect: Rect2) -> void:
	var c: Vector2 = Vector2(rect.end.x, rect.position.y + 30)
	draw_colored_polygon([c, c + Vector2(-CORNER, 0), c + Vector2(0, CORNER)], DeskPaint.INK_RED)
	draw_set_transform(c + Vector2(-20, 20), PI * 0.25)
	RefText.make(RefText.LABEL, 13, DeskPaint.SHEET, 2.0).draw(
		self, Vector2.ZERO, tr(&"DESK_ORDER"), "mm"
	)
	draw_set_transform(Vector2.ZERO)


func _draw_result(rect: Rect2) -> void:
	var ink: Color = DeskPaint.INK_DIM
	if _result == RequestRecord.RequestState.FULFILLED:
		ink = DeskPaint.INK_GREEN
	elif _result == RequestRecord.RequestState.FAILED:
		ink = DeskPaint.INK_RED
	var word: String = _status.to_upper()
	var face: RefText = RefFit.shrunk(
		RefText.make(RefText.LABEL, 20, Color(ink, 0.8), 3.0), word, SIZE.x - 48.0, 13
	)
	var half: float = face.width(word) * 0.5 + 12.0
	# In the free space under the two title lines, never over them.
	draw_set_transform(rect.end - Vector2(half + 12.0, 28.0), -0.06)
	var box: Rect2 = Rect2(-half, -15, half * 2.0, 30)
	draw_rect(box, Color(ink, 0.8), false, 3.0)
	face.draw(self, Vector2(0, 1), word, "mm")
	draw_set_transform(Vector2.ZERO)
