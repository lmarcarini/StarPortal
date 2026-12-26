class_name WireCard
extends Control
## One card on the wire (interface-reference.md section 4, ring_alerts): a bronze disc with the
## card's icon at the screen's left edge, in the card's colour (amber attention, green good news,
## red danger). The most pressing one is open, with its title, one line, up to two action keys and
## a small dismiss key beside it; the others open under the pointer or with keyboard focus. The
## full sentence is on the hover card. A key whose command would be refused is off with the
## refusal as its hover reason. A new card slides in from the left. Presses go out as
## [signal action_pressed]; the wire acts on them. A pinned card (not dismissible) has no close
## key.
## Bible: docs/content/interface-reference.md section 4

## The player pressed [param action] on this card.
signal action_pressed(card: WireCardData, action: WireAction)

## Row size and the distance from one row to the next, in pixels.
const ROW: Vector2 = Vector2(420, 58)
const PITCH: float = 68.0
const DISC_R: float = 27.0
const TEXT_X: float = 68.0
## The keys' sides, and the most action keys a card carries.
const KEY: float = 40.0
const CLOSE: float = 24.0
const MAX_KEYS: int = 2
## Seconds of the slide-in.
const SLIDE_SECONDS: float = 0.25
## Kinds that are good news (green).
const GOOD: Array[StringName] = [
	&"candidate_waiting", &"site_finished", &"team_returned", &"request_offered"
]

## Stays open with no pointer on it (the most pressing card).
var stays_open: bool = false:
	set(value):
		stays_open = value
		_sync_open()

var _data: WireCardData = null
var _line: String = ""
var _keys: Array[RefKey] = []
var _open: bool = false
var _title_width: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(DISC_R * 2.0, ROW.y)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_PASS


## Shows [param data] for [param state]; [param fresh] slides it in.
func show_card(data: WireCardData, state: GameState, fresh: bool) -> void:
	_data = data
	name = "Wire_" + data.kind
	_line = WireLine.of(data, state)
	tooltip_text = data.detail
	for key: RefKey in _keys:
		key.queue_free()
	_keys.clear()
	var shown: Array[WireAction] = shown_actions(data)
	for i: int in shown.size():
		_keys.append(_key(shown[i], state, i == 0))
	if data.dismissible:
		_keys.append(_key(dismiss_action(), state, false))
	_title_width = clampf(
		maxf(_title().width(tr(data.title_key)), _small().width(_line)), 60.0, _most_text()
	)
	_place_keys()
	if fresh:
		_arrive()
	_sync_open()


## The actions shown as keys: at most two; a card with more actions than fit shows its
## last (go to the screen) action. The dismiss key is apart, at the end.
static func shown_actions(data: WireCardData) -> Array[WireAction]:
	var actions: Array[WireAction] = data.actions.slice(0, MAX_KEYS)
	var last: WireAction = null if data.actions.is_empty() else data.actions.back()
	if data.actions.size() > MAX_KEYS and not last.view_id.is_empty():
		actions = [last]
	return actions


## The small last key's action: dismiss the card.
static func dismiss_action() -> WireAction:
	return WireAction.step(&"dismiss", &"dismiss", &"dismiss")


## The card's data.
func get_data() -> WireCardData:
	return _data


## The action keys, in order (the dismiss key last).
func get_keys() -> Array[RefKey]:
	return _keys.duplicate()


## Whether the title, the line and the keys show.
func is_open() -> bool:
	return _open


## The colour of [param data].
static func ink_of(data: WireCardData) -> Color:
	if data.severity == AlertEntry.ALARM:
		return RefPaint.RED
	return RefPaint.GREEN if GOOD.has(data.kind) else RefPaint.AMBER


func _process(_delta: float) -> void:
	_sync_open()


func _key(action: WireAction, state: GameState, primary: bool) -> RefKey:
	var key: RefKey = RefKey.new()
	key.name = String(action.id)
	key.icon_id = action.icon_id
	key.skin = RefKey.Finish.DISC
	var is_lit: bool = primary and action.special != &"dismiss"
	key.style = RefPaint.KeyStyle.AMBER if is_lit else RefPaint.KeyStyle.STEEL
	var refusal: StringName = action.refusal(state)
	key.set_help(action.help if refusal.is_empty() else WireText.refusal(refusal))
	key.disabled = not refusal.is_empty()
	key.pressed.connect(func() -> void: action_pressed.emit(_data, action))
	key.focus_entered.connect(_sync_open)
	key.focus_exited.connect(_sync_open.call_deferred)
	add_child(key)
	return key


func _place_keys() -> void:
	var x: float = TEXT_X + _title_width + 14.0
	for key: RefKey in _keys:
		var side: float = CLOSE if key.name == &"dismiss" else KEY
		key.size = Vector2(side, side)
		key.position = Vector2(x, (ROW.y - side) * 0.5)
		x += side + 7.0


func _arrive() -> void:
	var tween: Tween = create_tween()
	modulate.a = 0.0
	var home: float = position.x
	position.x = home - 40.0
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, SLIDE_SECONDS)
	tween.tween_property(self, "position:x", home, SLIDE_SECONDS)


func _sync_open() -> void:
	if not is_inside_tree() or _data == null:
		return
	var open: bool = stays_open or _has_focus_inside() or _is_pointed_at()
	if open == _open and _keys.all(func(k: RefKey) -> bool: return is_shown(k) == open):
		return
	_open = open
	for key: RefKey in _keys:
		_show_key(key, open)
	size.x = _open_width() if open else DISC_R * 2.0
	queue_redraw()


## Whether [param key] shows (a folded card's keys do not).
static func is_shown(key: RefKey) -> bool:
	return key.modulate.a > 0.0


## Shows [param key] or makes it clear: a folded card's keys keep their place in the focus order,
## and focus on one opens the card, but the pointer goes through them.
static func _show_key(key: RefKey, on: bool) -> void:
	key.modulate.a = 1.0 if on else 0.0
	key.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE


func _is_pointed_at() -> bool:
	return Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())


func _has_focus_inside() -> bool:
	return _keys.any(func(k: RefKey) -> bool: return k.has_focus())


func _open_width() -> float:
	var last: RefKey = null if _keys.is_empty() else _keys.back()
	return TEXT_X + _title_width if last == null else last.position.x + last.size.x


## The widest a card's words may be, with its keys still inside the row.
func _most_text() -> float:
	return ROW.x - TEXT_X - 14.0 - shown_actions(_data).size() * (KEY + 7.0) - CLOSE


func _title() -> RefText:
	return RefText.make(RefText.LABEL, 24, RefPaint.TEXT, 1.0)


func _small() -> RefText:
	return RefText.make(RefText.LABEL_MEDIUM, 19, Color8(214, 206, 184), 0.0)


func _draw() -> void:
	if _data == null:
		return
	if _open:
		RingPaint.soft_dark(self, Rect2(0, 0, _open_width() + 8.0, ROW.y), 0.6)
	var centre: Vector2 = Vector2(DISC_R, ROW.y * 0.5)
	var ink: Color = ink_of(_data)
	if ink == RefPaint.RED:
		RingPaint.glow(self, centre, DISC_R, RefPaint.RED)
	RingPaint.disc(self, centre, DISC_R)
	RefIcons.draw(self, _data.icon_id, Rect2(centre - Vector2(14, 14), Vector2(28, 28)), ink)
	if not _open:
		return
	var title: RefText = _title()
	var name_text: String = RefFit.clipped(title, tr(_data.title_key).capitalize(), _title_width)
	var name_y: float = ROW.y * 0.5 if _line.is_empty() else 18.0
	title.draw_soft(self, Vector2(TEXT_X, name_y), name_text, "lm")
	var small: RefText = _small()
	small.draw_soft(self, Vector2(TEXT_X, 42), RefFit.clipped(small, _line, _title_width), "lm")
