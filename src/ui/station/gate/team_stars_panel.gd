class_name TeamStarsPanel
extends Control
## The mission sheet's Hazards (M18-06, docs/content/m18-simple-record.md section 6; stars from
## M10-05 and M12-03): a HAZARDS heading, then one TeamStars row per threat category the player
## sees and the Medic's passive row, each with five whole stars. Rows of the leader's profession
## are lit in its purpose colour. No known-threat column and no lamps: the player reads the
## hazards from the photo and the one threat level. Each row has a hover card (who rolls it).
## Drawn on paper; changes nothing.
## Bible: docs/content/m18-simple-record.md section 6; m10-many-teams.md section 4

## Width of the panel.
const WIDTH: float = 304.0
## Height of the heading and of one row.
const HEAD_HEIGHT: float = 20.0
const ROW_HEIGHT: float = 15.0
## x of the first star.
const STARS_X: float = WIDTH - 5 * 13.0
## Side of one star and the gap after it.
const STAR: float = 11.0
const STAR_GAP: float = 2.0
## Most rows: six categories and the Medic's.
const MAX_ROWS: int = 7

var _rows: Array[TeamStars.Row] = []
var _names: Dictionary[StringName, String] = {}
var _cells: Array[Control] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in MAX_ROWS:
		var cell := Control.new()
		cell.name = "Row_%d" % index
		cell.position = Vector2(0, HEAD_HEIGHT + index * ROW_HEIGHT)
		cell.size = Vector2(WIDTH, ROW_HEIGHT)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.focus_mode = Control.FOCUS_NONE
		cell.visible = false
		add_child(cell)
		_cells.append(cell)
	_resize()


## Shows the team of [param people] (leader first) in [param state].
func show_team(state: GameState, people: Array[StringName]) -> void:
	_rows = TeamStars.rows(state, people)
	_names.clear()
	for row: TeamStars.Row in _rows:
		var person: PersonState = state.staff.find_person(row.roller_id)
		_names[row.role] = "" if person == null else person.name
	for index: int in _cells.size():
		_cells[index].visible = index < _rows.size()
		if index < _rows.size():
			_set_help(_cells[index], help_text(_rows[index], _names[_rows[index].role]))
	_resize()
	queue_redraw()


## Every row of the team, in TeamStars order.
func get_rows() -> Array[TeamStars.Row]:
	return _rows


## The hover texts of the hazard rows nobody on the team can roll, in order.
func weak_lines() -> Array[String]:
	var lines: Array[String] = []
	for row: TeamStars.Row in _rows:
		if not row.is_passive() and row.roller_id.is_empty():
			lines.append(help_text(row, ""))
	return lines


## The hover text of [param row], rolled by [param roller_name]: who rolls it, or that nobody can.
func help_text(row: TeamStars.Row, roller_name: String) -> String:
	if row.is_passive():
		return tr(&"TEAM_STARS_HELP_MEDICAL")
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
	var head: RefText = RefText.make(RefText.LABEL, 14, Color8(90, 84, 66), 2.0)
	head.draw(self, Vector2.ZERO, tr(&"STATION_HAZARDS"))
	var y: float = HEAD_HEIGHT
	for row: TeamStars.Row in _rows:
		_draw_row(row, Vector2(0, y))
		y += ROW_HEIGHT


func _draw_row(row: TeamStars.Row, origin: Vector2) -> void:
	var lit: Color = PurposeLook.colour(PurposeRules.of_role(row.role))
	var ink: Color = lit if row.is_purpose else RefPaint.INK
	var label: RefText = RefText.make(RefText.LABEL, 12, ink, 1.0)
	label.draw(self, origin, tr(row.check_key).to_upper())
	for star: int in 5:
		var centre: Vector2 = origin + Vector2(STARS_X + star * (STAR + STAR_GAP) + STAR / 2, 7)
		_draw_star(centre, row.stars > star, ink)


## One star at [param centre]: full, or an empty outline.
func _draw_star(centre: Vector2, full: bool, ink: Color) -> void:
	var points: PackedVector2Array = star_points(centre, STAR / 2)
	if full:
		draw_colored_polygon(points, ink)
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


func _resize() -> void:
	custom_minimum_size = Vector2(WIDTH, HEAD_HEIGHT + maxi(_rows.size(), 1) * ROW_HEIGHT)
	size = custom_minimum_size


func _set_help(cell: Control, text: String) -> void:
	var card: HoverCard = cell.get_meta(&"card") if cell.has_meta(&"card") else null
	if card == null:
		cell.set_meta(&"card", HoverCard.attach(cell, text))
	else:
		card.set_text(text)
