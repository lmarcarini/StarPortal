class_name TrayFlow
extends RefCounted
## How the tiles of one console tray (Build, Staff) are laid out: one row that scrolls sideways,
## or a grid of several rows ([TrayGrid] chooses). The tiles stay the same nodes in both, so a
## pick or a drag works alike, and a drag goes on while the layout changes.
## Bible: docs/content/interface-reference.md section 8

enum Mode { STRIP, GRID }

## Tiles side by side in the grid.
const COLUMNS: int = 6
## More than any tray holds: a strip is a grid of one row.
const ONE_ROW: int = 1000
## The tallest grid, in pixels (four rows of faces); more rows scroll down.
const MAX_HEIGHT: float = 540.0

## Holds the tiles.
var list: GridContainer = GridContainer.new()
var mode: Mode = Mode.STRIP
## The tile whose drag began, until the row scrolled to it; else null.
var held: Button = null

var _scroll: ScrollContainer = null
var _frame: Control = null
var _cell: Vector2 = Vector2.ZERO
var _margin: float = 0.0


## Lays tiles of [param cell] pixels out in [param scroll]. [param frame] is the control whose
## least height makes room for them, [param margin] pixels more than the tiles.
func _init(scroll: ScrollContainer, frame: Control, cell: Vector2, margin: float) -> void:
	_scroll = scroll
	_frame = frame
	_cell = cell
	_margin = margin
	_scroll.add_child(list)
	show_as(Mode.STRIP)


## Sets [param pixels] between two tiles.
func set_gap(pixels: int) -> void:
	list.add_theme_constant_override(&"h_separation", pixels)
	list.add_theme_constant_override(&"v_separation", pixels)


## Lays the tiles out as [param wanted], and makes room for their rows.
func show_as(wanted: Mode) -> void:
	var grid: bool = wanted == Mode.GRID
	if mode != wanted:
		_scroll.scroll_horizontal = 0
		_scroll.scroll_vertical = 0
	mode = wanted
	list.columns = COLUMNS if grid else ONE_ROW
	_scroll.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED if grid else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	)
	_scroll.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_AUTO if grid else ScrollContainer.SCROLL_MODE_DISABLED
	)
	_frame.custom_minimum_size.y = height(wanted)


## The height of the tray laid out as [param wanted].
func height(wanted: Mode) -> float:
	if wanted == Mode.STRIP:
		return _cell.y + _margin
	var rows: int = ceili(float(tiles().size()) / COLUMNS)
	return minf(_length(maxi(rows, 1), _cell.y) + _margin, MAX_HEIGHT)


## Whether one row of the tiles is wider than [param width] pixels.
func overflows(width: float) -> bool:
	return _length(tiles().size(), _cell.x) > width


## The tiles shown now.
func tiles() -> Array[Button]:
	var found: Array[Button] = []
	for child: Node in list.get_children():
		if child is Button and not child.is_queued_for_deletion():
			found.append(child as Button)
	return found


## Scrolls to the tile being dragged, else to the picked one, if any.
func reveal_picked() -> void:
	var found: Button = held if is_instance_valid(held) else null
	held = null
	for tile: Button in tiles():
		if found == null and tile.button_pressed:
			found = tile
	if found != null and found.is_inside_tree():
		_scroll.ensure_control_visible(found)


func _length(count: int, side: float) -> float:
	return count * side + maxi(count - 1, 0) * list.get_theme_constant(&"h_separation")
