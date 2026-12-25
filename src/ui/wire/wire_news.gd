class_name WireNews
extends Control
## The wire's news line: one slim plate under the cards for everything that only informs (a
## room finished, a report paid, research done). It shows the newest item and how many more
## there are; the hover text lists them all. Its strip drains as its time runs out. One key
## goes to the newest item's place, the other dismisses the line. It makes no sound.
## Bible: docs/content/interface-reference.md section 4 (the wire)

## The player pressed [param action] for the newest item, [param news].
signal action_pressed(news: WireCardData, action: WireAction)

## Plate size, in pixels.
const SIZE: Vector2 = Vector2(368, 40)
## Key size.
const KEY: Vector2 = Vector2(30, 28)
## Where the text starts.
const TEXT_X: float = 44.0

var _news: Array[WireCardData] = []
var _drain: float = 1.0
var _label: Label = Label.new()
var _go: RefKey = RefKey.new()
var _close: RefKey = RefKey.new()
var _on_ring: bool = false


func _init() -> void:
	name = &"WireNews"
	custom_minimum_size = SIZE
	size = SIZE
	visible = false
	mouse_filter = Control.MOUSE_FILTER_PASS
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.clip_text = true
	_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override(&"font", RefText.LABEL_MEDIUM)
	_label.add_theme_font_size_override(&"font_size", 18)
	_label.add_theme_color_override(&"font_color", RefPaint.TEXT)
	add_child(_label)
	_set_up_key(_close, WireCard.dismiss_action(), SIZE.x - KEY.x - 6.0)
	_set_up_key(_go, WireAction.go(&"go_to", &"go_to", &""), SIZE.x - KEY.x * 2.0 - 12.0)
	_label.position = Vector2(TEXT_X, 0)
	_label.size = Vector2(_go.position.x - TEXT_X - 6.0, SIZE.y)


func _ready() -> void:
	_go.set_help("WIRE_KEY_GO_TO")
	_close.set_help("WIRE_KEY_DISMISS")


## Shows the line with no plate behind it ([param on]: the Ring overlay).
func set_on_ring(on: bool) -> void:
	_on_ring = on
	for key: RefKey in get_keys():
		key.skin = RefKey.Finish.DISC if on else RefKey.Finish.PLATE
	_label.add_theme_constant_override(&"outline_size", 6 if on else 0)
	_label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.55))
	queue_redraw()


## Shows [param news], newest first; hidden when there is none.
func show_news(news: Array[WireCardData]) -> void:
	_news = news.duplicate()
	visible = not _news.is_empty()
	if _news.is_empty():
		return
	var more: int = _news.size() - 1
	_label.text = WireLine.news(_news[0]) + ("  +%d" % more if more > 0 else "")
	tooltip_text = "\n".join(_news.map(WireLine.news))
	queue_redraw()


## Shows [param share] (0 to 1) of the line's time left on its strip.
func set_drain(share: float) -> void:
	_drain = clampf(share, 0.0, 1.0)
	queue_redraw()


## The share of time left drawn on the strip.
func get_drain() -> float:
	return _drain


## The line's words.
func get_text() -> String:
	return _label.text


## The keys: go there, dismiss.
func get_keys() -> Array[RefKey]:
	return [_go, _close]


func _set_up_key(key: RefKey, action: WireAction, x: float) -> void:
	key.name = String(action.id)
	key.icon_id = action.icon_id
	key.size = KEY
	key.position = Vector2(x, (SIZE.y - KEY.y) * 0.5 - 1.0)
	key.pressed.connect(_on_key.bind(action))
	add_child(key)


## Dismiss is the line's own; going there runs the newest item's own key.
func _on_key(action: WireAction) -> void:
	if _news.is_empty():
		return
	var own: Array[WireAction] = _news[0].actions
	var is_dismiss: bool = action.special == &"dismiss" or own.is_empty()
	action_pressed.emit(_news[0], action if is_dismiss else own.back())


func _draw() -> void:
	if _news.is_empty():
		return
	if _on_ring:
		RingPaint.soft_dark(self, Rect2(Vector2.ZERO, SIZE), 0.65)
	else:
		RefPaint.steel_plate(self, Rect2(Vector2.ZERO, SIZE), true, false)
	var full: float = SIZE.y - 4.0
	draw_rect(Rect2(2, 2, 4, full), RefPaint.DIM.darkened(0.7))
	draw_rect(Rect2(2, 2 + full * (1.0 - _drain), 4, full * _drain), RefPaint.DIM)
	RefIcons.draw(self, _news[0].icon_id, Rect2(15, 10, 20, 20), RefPaint.DIM)
