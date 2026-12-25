class_name WireDisc
extends WireCard
## A wire card on the Ring overlay: a bronze disc with the card's icon at the screen's left edge.
## The most pressing one is open, with its title, its line and its keys beside it; the others
## open under the pointer or with keyboard focus. Nothing but the disc is there otherwise.
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)

## Row size and the distance from one row to the next, in pixels.
const ROW: Vector2 = Vector2(420, 58)
const PITCH: float = 68.0
const DISC_R: float = 27.0
const TEXT_X: float = 68.0
const DISC_KEY: float = 40.0
const DISC_CLOSE: float = 24.0

## Stays open with no pointer on it (the most pressing card).
var stays_open: bool = false:
	set(value):
		stays_open = value
		_sync_open()

var _open: bool = false
var _title_width: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(DISC_R * 2.0, ROW.y)
	size = custom_minimum_size


func show_card(data: WireCardData, state: GameState, fresh: bool) -> void:
	super(data, state, fresh)
	var style: RefText = RefText.make(RefText.LABEL, 24, RefPaint.TEXT, 1.0)
	var small: RefText = _small()
	_title_width = clampf(
		maxf(style.width(tr(data.title_key)), small.width(_line)), 60.0, _most_text()
	)
	var x: float = TEXT_X + _title_width + 14.0
	for key: RefKey in _keys:
		var closes: bool = key.name == &"dismiss"
		var side: float = DISC_CLOSE if closes else DISC_KEY
		key.skin = RefKey.Finish.DISC
		key.size = Vector2(side, side)
		key.position = Vector2(x, (ROW.y - side) * 0.5)
		key.focus_entered.connect(_sync_open)
		key.focus_exited.connect(_sync_open.call_deferred)
		x += side + 7.0
	_sync_open()


func _process(_delta: float) -> void:
	_sync_open()


## Whether the title, the line and the keys show.
func is_open() -> bool:
	return _open


func _sync_open() -> void:
	if not is_inside_tree() or _data == null:
		return
	var open: bool = stays_open or _has_focus_inside() or _is_pointed_at()
	if open == _open and _keys.all(func(k: RefKey) -> bool: return k.visible == open):
		return
	_open = open
	for key: RefKey in _keys:
		key.visible = open
	size.x = _open_width() if open else DISC_R * 2.0
	queue_redraw()


func _is_pointed_at() -> bool:
	return Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())


func _has_focus_inside() -> bool:
	return _keys.any(func(k: RefKey) -> bool: return k.has_focus())


func _open_width() -> float:
	var last: RefKey = null if _keys.is_empty() else _keys.back()
	return TEXT_X + _title_width if last == null else last.position.x + last.size.x


## The widest a card's words may be, with its keys still inside the row.
func _most_text() -> float:
	return ROW.x - TEXT_X - 14.0 - shown_actions(_data).size() * (DISC_KEY + 7.0) - DISC_CLOSE


func _small() -> RefText:
	return RefText.make(RefText.LABEL_MEDIUM, 19, Color8(214, 206, 184), 0.0)


func _draw() -> void:
	if _data == null:
		return
	if _open:
		RingPaint.soft_dark(self, Rect2(0, 0, _open_width() + 8.0, ROW.y), 0.6)
	var centre: Vector2 = Vector2(DISC_R, ROW.y * 0.5)
	var ink: Color = strip_of(_data)
	if ink == RefPaint.RED:
		RingPaint.glow(self, centre, DISC_R, RefPaint.RED)
	RingPaint.disc(self, centre, DISC_R)
	RefIcons.draw(self, _data.icon_id, Rect2(centre - Vector2(14, 14), Vector2(28, 28)), ink)
	if not _open:
		return
	var title: RefText = RefText.make(RefText.LABEL, 24, RefPaint.TEXT, 1.0)
	var one_line: bool = _line.is_empty()
	var name_text: String = RefFit.clipped(title, tr(_data.title_key).capitalize(), _title_width)
	title.draw_soft(self, Vector2(TEXT_X, ROW.y * 0.5 if one_line else 18.0), name_text, "lm")
	var small: RefText = _small()
	small.draw_soft(self, Vector2(TEXT_X, 42), RefFit.clipped(small, _line, _title_width), "lm")
