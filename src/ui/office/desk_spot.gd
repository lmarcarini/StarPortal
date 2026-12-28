class_name DeskSpot
extends Button
## The place to click on one thing of the 3D desk: a see-through button in the thing's outline.
## Under the pointer or with focus the thing warms and its name stands over it on a small dark
## plate, with one line on what is in it. It draws nothing else.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Seconds the thing takes to warm.
const WARM_SECONDS: float = 0.12
## Kept clear of the window's edges.
const EDGE: float = 12.0
## Room round the outline for the pointer.
const MARGIN: float = 4.0

## The thing's name in the model (OfficeDesk3D.THINGS).
var thing: StringName = &""
## The line under the name.
var detail: String = ""

var _title: String = ""
var _outline: PackedVector2Array = []
var _stage: DeskStage = null
var _warmth: float = 0.0


## A spot over [param on_thing] of [param stage].
static func make(on_thing: StringName, stage: DeskStage) -> DeskSpot:
	var made := DeskSpot.new()
	made.name = String(on_thing) + "Spot"
	made.thing = on_thing
	made._stage = stage
	return made


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	visibility_changed.connect(_cool)


func _process(delta: float) -> void:
	var goal: float = 1.0 if is_pointed() else 0.0
	z_index = 50 if is_pointed() else 0
	if is_equal_approx(_warmth, goal):
		return
	_warmth = move_toward(_warmth, goal, delta / WARM_SECONDS)
	_show_warmth()


func _has_point(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point, _outline)


func _draw() -> void:
	if not is_pointed() or _title.is_empty():
		return
	if has_focus(true):
		var closed: PackedVector2Array = _outline.duplicate()
		closed.append(_outline[0])
		draw_polyline(closed, RefPaint.AMBER_HI, 2.5, true)
	_draw_name()


## Whether the pointer is on the thing, or focus the player can see.
func is_pointed() -> bool:
	return is_hovered() or has_focus(true)


## Names the thing [param title], with [param line] under it.
func say(title: String, line: String) -> void:
	if title == _title and line == detail:
		return
	_title = title
	detail = line
	accessibility_name = title
	accessibility_description = line
	queue_redraw()


## The name over the thing.
func get_title() -> String:
	return _title


## Stands over the thing's outline in a view of [param view] pixels.
func fit(view: Vector2) -> void:
	var dots: PackedVector2Array = _stage.get_scene().outline_of(thing, view)
	var grown: Array[PackedVector2Array] = Geometry2D.offset_polygon(dots, MARGIN)
	if not grown.is_empty():
		dots = grown[0]
	var window: PackedVector2Array = [Vector2.ZERO, Vector2(view.x, 0), view, Vector2(0, view.y)]
	var seen: Array[PackedVector2Array] = Geometry2D.intersect_polygons(dots, window)
	if not seen.is_empty():
		dots = seen[0]
	var box := Rect2(dots[0], Vector2.ZERO)
	for dot: Vector2 in dots:
		box = box.expand(dot)
	position = box.position
	size = box.size
	_outline = Transform2D(0.0, -box.position) * dots


func _cool() -> void:
	if not is_visible_in_tree() and _warmth > 0.0:
		_warmth = 0.0
		_show_warmth()


func _show_warmth() -> void:
	_stage.get_scene().warm(thing, _warmth)
	_stage.wake()


## The plate with the name, over the thing's top, inside the window.
func _draw_name() -> void:
	var name_style: RefText = RefText.make(RefText.LABEL, 22, RefPaint.AMBER_HI, 1.0)
	var line_style: RefText = RefText.make(RefText.LABEL_MEDIUM, 19, RefPaint.TEXT)
	var wide: float = maxf(name_style.width(_title), line_style.width(detail)) + 32.0
	var plate := Vector2(wide, 36.0 if detail.is_empty() else 62.0)
	var screen: Vector2 = get_parent_area_size()
	var at := Vector2((size.x - plate.x) * 0.5, -plate.y - 6.0)
	at.x = clampf(at.x, EDGE - position.x, screen.x - EDGE - plate.x - position.x)
	at.y = maxf(at.y, DeskLayout.NAMES_TOP - position.y)
	RingPaint.plate(self, Rect2(at, plate))
	var middle: float = at.x + plate.x * 0.5
	name_style.draw(self, Vector2(middle, at.y + 20.0), _title, "mm")
	if not detail.is_empty():
		line_style.draw(self, Vector2(middle, at.y + 44.0), detail, "mm")
