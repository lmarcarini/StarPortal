class_name TrayGrid
extends Control
## Opens the Base console's Build and Staff trays from one row into a grid (owner request,
## 2026-12-31): a key over the tray's right end shows when the row is too long to see whole; the
## grid grows upwards on a dark plate, and the tabs ride on top of it. Picking a room or a person
## closes it, as does Esc or (B); while a face is dragged it folds to one row, so that no room is
## covered, and then opens again.
## Bible: docs/content/interface-reference.md section 8

## Width of the tray while it is a grid, in pixels (it ends before the Ring).
const WIDTH: float = 744.0
## Side of the key, in pixels.
const KEY: float = 38.0
## Pixels of plate around the tray and its tabs.
const EDGE: float = 10.0

## Opens the grid, or closes it.
var key: RefKey = RefKey.new()

## What the player asked for; what shows now also depends on the tab, the tiles and a drag.
var _wanted: TrayFlow.Mode = TrayFlow.Mode.STRIP
var _shown: TrayFlow.Mode = TrayFlow.Mode.STRIP
var _flows: Dictionary[StringName, TrayFlow] = {}
var _tabs: BaseSubTabs = null
var _tray: Control = null
var _modes: Control = null


func _init() -> void:
	name = &"TrayGrid"
	z_index = 1
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.name = &"TrayGridKey"
	key.z_index = 1
	key.skin = RefKey.Finish.DISC
	key.pressed.connect(toggle)
	_dress_key()


## Opens [param tray], under the tabs [param modes], for the sub-tab [param tabs] shows.
func bind(tabs: BaseSubTabs, tray: Control, modes: Control) -> void:
	_tabs = tabs
	_tray = tray
	_modes = modes
	refresh()


## The tray of sub-tab [param tab] is laid out by [param flow].
func add_flow(tab: StringName, flow: TrayFlow) -> void:
	_flows[tab] = flow


## Whether a grid shows now.
func is_open() -> bool:
	return _shown == TrayFlow.Mode.GRID


## Where the open grid ends on the right, or 0 while there is none.
func right_edge() -> float:
	return get_rect().end.x if is_open() else 0.0


## Opens the grid, or closes it.
func toggle() -> void:
	_wanted = TrayFlow.Mode.STRIP if is_open() else TrayFlow.Mode.GRID
	refresh()


## Back to one row, at the picked tile.
func close() -> void:
	_wanted = TrayFlow.Mode.STRIP
	refresh()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		refresh()


## Lays the shown tray, its tabs, the plate and the key out.
func refresh() -> void:
	if _tabs == null:
		return
	var flow: TrayFlow = _flows.get(_tabs.shown())
	var strip: Rect2 = BaseLayout.REGIONS[&"base_console_tray"]
	var folds: bool = flow != null and flow.overflows(strip.size.x)
	var before: TrayFlow.Mode = _shown
	_shown = _wanted if folds and not _is_dragging() else TrayFlow.Mode.STRIP
	if flow != null:
		flow.show_as(_shown)
	key.visible = folds
	_place(strip if not is_open() else grid_rect(flow.height(_shown)))
	if before == _shown:
		return
	_dress_key()
	queue_redraw()
	if flow != null and not is_open():
		_reveal_soon(flow)


## The tray's region for a grid [param height] pixels tall: its foot stays where the row's is.
static func grid_rect(height: float) -> Rect2:
	var strip: Rect2 = BaseLayout.REGIONS[&"base_console_tray"]
	return Rect2(strip.position.x, strip.end.y - height, WIDTH, height)


func _place(tray: Rect2) -> void:
	var strip: Rect2 = BaseLayout.REGIONS[&"base_console_tray"]
	var words: Rect2 = BaseLayout.REGIONS[&"base_console_modes"]
	_tray.position = tray.position
	_tray.size = tray.size
	_modes.position = words.position + Vector2(0, tray.position.y - strip.position.y)
	key.size = Vector2(KEY, KEY)
	key.position = Vector2(tray.end.x - KEY, _modes.position.y)
	mouse_filter = MOUSE_FILTER_STOP if is_open() else MOUSE_FILTER_IGNORE
	var plate: Rect2 = tray.expand(_modes.position).grow(EDGE)
	plate.end.y = strip.end.y
	position = plate.position
	size = plate.size


func _draw() -> void:
	if is_open():
		RingPaint.plate(self, Rect2(Vector2.ZERO, size))


func _dress_key() -> void:
	key.icon_id = &"down" if is_open() else &"grid"
	key.set_help(&"BASE_TRAY_ROW" if is_open() else &"BASE_TRAY_GRID")


func _is_dragging() -> bool:
	return is_inside_tree() and get_viewport().gui_is_dragging()


## The row has its width a frame after the grid closed.
func _reveal_soon(flow: TrayFlow) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	flow.reveal_picked()
