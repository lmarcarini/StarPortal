class_name TeamStarsPanel
extends Control
## The team's stars on the mission sheet and the order sheet (M10-05,
## docs/content/m10-many-teams.md section 4): the five TeamStars rows in two columns, each the
## check's name and five stars (half stars for backups). The leader's row is lit in its purpose
## colour; a row the trip checks with nobody of the profession shows a red NONE; Archaeology
## (no field checks yet) is greyed. Each row has a hover card (pointer or focus) naming who would
## roll it and the backups. Drawn on paper; changes nothing.
## Bible: docs/content/m10-many-teams.md section 4

## Size of the panel.
const SIZE: Vector2 = Vector2(304, 45)
## Height of one row.
const ROW_HEIGHT: float = 15.0
## Rows in the first column.
const FIRST_COLUMN: int = 3
## Width of one column.
const COLUMN_WIDTH: float = 148.0
## Side of one star and the gap after it.
const STAR: float = 11.0
const STAR_GAP: float = 2.0
## Ink of a greyed row.
const GREY: Color = Color(0.47, 0.45, 0.38, 0.55)

var _rows: Array[TeamStars.Row] = []
var _names: Dictionary[StringName, String] = {}
var _cells: Array[Control] = []


func _ready() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in TeamStars.ROLES.size():
		var cell := Control.new()
		cell.name = "Row_%s" % String(TeamStars.ROLES[index]).trim_prefix("role_")
		cell.position = _cell_origin(index)
		cell.size = Vector2(COLUMN_WIDTH, ROW_HEIGHT)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.focus_mode = Control.FOCUS_NONE
		add_child(cell)
		_cells.append(cell)


## Shows the team of [param people] (leader first) in [param state] on a trip of
## [param purpose].
func show_team(state: GameState, people: Array[StringName], purpose: int) -> void:
	_rows = TeamStars.rows(state, people, purpose)
	_names.clear()
	for row: TeamStars.Row in _rows:
		var person: PersonState = state.staff.find_person(row.roller_id)
		_names[row.role] = "" if person == null else person.name
	for index: int in mini(_rows.size(), _cells.size()):
		_set_help(_cells[index], help_text(_rows[index], _names[_rows[index].role]))
	queue_redraw()


## The rows shown.
func get_rows() -> Array[TeamStars.Row]:
	return _rows


## The hover texts of the weak rows (checked by the trip, nobody of the profession), in order.
func weak_lines() -> Array[String]:
	var lines: Array[String] = []
	for row: TeamStars.Row in _rows:
		if row.is_weak():
			lines.append(help_text(row, ""))
	return lines


## The hover text of [param row], rolled by [param roller_name].
func help_text(row: TeamStars.Row, roller_name: String) -> String:
	if row.role == StartingStaff.MEDIC:
		return tr(&"TEAM_STARS_HELP_MEDICAL")
	if not row.has_checks:
		return tr(&"TEAM_STARS_HELP_NO_CHECKS")
	if row.roller_id.is_empty():
		var role_text: String = PersonnelText.role_name(row.role).to_lower()
		return tr(&"STATION_WEAK_ROLE").format({"role": role_text})
	var text: String = tr(&"TEAM_STARS_HELP_ROLLER").format(
		{"name": roller_name, "rank": row.skill}
	)
	if row.backups > 0:
		text += " " + tr(&"TEAM_STARS_HELP_BACKUPS").format({"count": row.backups})
	return text


func _draw() -> void:
	for index: int in _rows.size():
		_draw_row(_rows[index], _cell_origin(index))


func _draw_row(row: TeamStars.Row, origin: Vector2) -> void:
	var greyed: bool = not row.has_checks and row.role != StartingStaff.MEDIC
	var lit: Color = PurposeLook.colour(PurposeRules.of_role(row.role))
	var ink: Color = GREY if greyed else (lit if row.is_purpose else RefPaint.INK)
	var label: RefText = RefText.make(RefText.LABEL, 12, ink, 1.0)
	label.draw(self, origin + Vector2(0, 0), tr(row.check_key))
	var stars_x: float = COLUMN_WIDTH - 5 * (STAR + STAR_GAP)
	if row.is_weak():
		var none: RefText = RefText.make(RefText.LABEL, 12, RefPaint.RED.darkened(0.25), 1.0)
		none.draw(self, origin + Vector2(stars_x, 0), tr(&"TEAM_STARS_NONE"))
		return
	if greyed:
		return
	var fill: Color = lit if row.is_purpose else RefPaint.INK
	for star: int in 5:
		var centre: Vector2 = origin + Vector2(stars_x + star * (STAR + STAR_GAP) + STAR / 2, 7)
		var amount: float = clampf(row.stars - star, 0.0, 1.0)
		_draw_star(centre, amount, fill)


## One star at [param centre]: full, half (left half filled) or an empty outline.
func _draw_star(centre: Vector2, amount: float, ink: Color) -> void:
	var points: PackedVector2Array = star_points(centre, STAR / 2)
	if amount >= 1.0:
		draw_colored_polygon(points, ink)
	elif amount >= 0.5:
		var left: PackedVector2Array = (
			Geometry2D.clip_polygons(points, _right_half(centre, STAR))[0]
		)
		draw_colored_polygon(left, ink)
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, Color(ink, 0.8), 1.0, true)


## The ten points of a five-pointed star of [param radius] at [param centre], point up.
static func star_points(centre: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 10:
		var r: float = radius if i % 2 == 0 else radius * 0.45
		var angle: float = -PI / 2 + i * PI / 5
		points.append(centre + Vector2(cos(angle), sin(angle)) * r)
	return points


static func _right_half(centre: Vector2, side: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(centre.x, centre.y - side),
			Vector2(centre.x + side, centre.y - side),
			Vector2(centre.x + side, centre.y + side),
			Vector2(centre.x, centre.y + side),
		]
	)


func _cell_origin(index: int) -> Vector2:
	var column: int = 0 if index < FIRST_COLUMN else 1
	var line: int = index if index < FIRST_COLUMN else index - FIRST_COLUMN
	return Vector2(column * (COLUMN_WIDTH + 8.0), line * ROW_HEIGHT)


func _set_help(cell: Control, text: String) -> void:
	var card: HoverCard = cell.get_meta(&"card") if cell.has_meta(&"card") else null
	if card == null:
		cell.set_meta(&"card", HoverCard.attach(cell, text))
	else:
		card.set_text(text)
