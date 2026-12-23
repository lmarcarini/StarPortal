class_name FolderTab
extends Button
## A folder tab above an open location on the desk (M18-07): a manila tab with a small Drone
## photo and the location's name (or its code while unnamed), raised when it is the one open, a
## paper clip on top. Draws itself.
## Bible: docs/content/m18-simple-record.md section 7

## The location on the tab.
var world_id: StringName = &""

var _thumb := WorldThumb.new()
var _words: String = ""
var _open: bool = false


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	RefKeyLook.clear_boxes(self)
	_thumb.custom_minimum_size = Vector2(40, 26)
	_thumb.size = Vector2(40, 26)
	add_child(_thumb)
	for event: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		event.connect(queue_redraw)


## Shows [param world] of [param state], raised when [param is_open].
func show_world(state: GameState, world: StringName, is_open: bool) -> void:
	world_id = world
	name = "Tab_" + String(world)
	_open = is_open
	var given: String = state.worlds.name_of(world)
	_words = given.to_upper() if not given.is_empty() else AddressCode.of_world(world, state)
	tooltip_text = RecordText.title(state, world)
	_thumb.show_world(world)
	queue_redraw()


## The words on the tab.
func get_words() -> String:
	return _words


## True when the tab's location is the one open.
func is_open() -> bool:
	return _open


func _draw() -> void:
	var top: float = 0.0 if _open else 8.0
	var tab := Rect2(Vector2(0, top), Vector2(size.x, size.y - top + 6))
	DeskPaint.shadow(self, tab)
	DeskPaint.sheet(self, tab, DeskPaint.MANILA.lightened(0.1 if _open else 0.0))
	_thumb.position = Vector2(6, top + 10)
	var words: RefText = MissionSheetPaint.fitted(
		RefText.LABEL, 16, DeskPaint.INK, 1.0, _words, size.x - 56
	)
	words.draw(self, Vector2(52, top + 23), _words, "lm")
	draw_rect(Rect2(size.x * 0.5 - 5, top - 8, 10, 16), Color8(170, 172, 168), false, 2.0)
	if has_focus(true) or is_hovered():
		RefPaint.outline(self, tab.grow(2.0), RefPaint.AMBER_HI, 2.0)
