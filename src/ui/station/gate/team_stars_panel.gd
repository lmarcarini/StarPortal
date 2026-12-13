class_name TeamStarsPanel
extends Control
## The team's stars on the mission sheet and the order sheet (M12-03,
## docs/content/location-record.md section 3; M10-05): one TeamStars row per threat category, then
## the Medic's passive row. Only the categories the base knows something of on the destination
## show; the rest fold into one "UNKNOWN THREATS 3" line (noise audit, 2026-12-12). Each row: the
## category, the threat known ("LOW–MOD" from the photo, the level once measured), a red lamp where
## the stars are not at least one above that threat (TeamStars.LAMP_MARGIN), and five whole stars.
## Rows of the leader's profession are lit in its purpose colour. Under the rows, the "Brings back"
## line: the record sections the team's professions fill (BringsBackText). Each row and the line
## have a hover card (pointer or focus). Drawn on paper; changes nothing.
## Bible: docs/content/location-record.md section 3; m10-many-teams.md section 4

## Width of the panel.
const WIDTH: float = 304.0
## Height of one row.
const ROW_HEIGHT: float = 15.0
## Height of the Brings back line.
const LINE_HEIGHT: float = 18.0
## x of the known threat, of the lamp's centre and of the first star.
const LEVEL_X: float = 112.0
const LAMP_X: float = 214.0
const STARS_X: float = WIDTH - 5 * 13.0
## Side of one star and the gap after it.
const STAR: float = 11.0
const STAR_GAP: float = 2.0
## Radius of the red lamp.
const LAMP_RADIUS: float = 4.5
## Ink of an unknown threat.
const GREY: Color = Color(0.47, 0.45, 0.38, 0.75)
## Most rows: six categories and the Medic's.
const MAX_ROWS: int = 7

var _rows: Array[TeamStars.Row] = []
## The rows drawn: the known categories, then the Medic's.
var _shown: Array[TeamStars.Row] = []
## Categories with nothing known, drawn as one line after the known ones.
var _unknown: int = 0
var _names: Dictionary[StringName, String] = {}
var _roles: Array[StringName] = []
var _cells: Array[Control] = []
var _line_cell: Control = Control.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in MAX_ROWS:
		var cell := Control.new()
		cell.name = "Row_%d" % index
		cell.position = Vector2(0, index * ROW_HEIGHT)
		cell.size = Vector2(WIDTH, ROW_HEIGHT)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.focus_mode = Control.FOCUS_NONE
		cell.visible = false
		add_child(cell)
		_cells.append(cell)
	_line_cell.name = "BringsBack"
	_line_cell.size = Vector2(WIDTH, LINE_HEIGHT)
	_line_cell.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_line_cell)
	_resize()


## Shows the team of [param people] (leader first) in [param state], against what is known of
## [param world_id].
func show_team(state: GameState, people: Array[StringName], world_id: StringName) -> void:
	_rows = TeamStars.rows(state, people, world_id)
	_shown = []
	_unknown = 0
	for row: TeamStars.Row in _rows:
		if row.is_passive() or row.known.confidence != WorldReport.Confidence.NONE:
			_shown.append(row)
		else:
			_unknown += 1
	_names.clear()
	_roles.clear()
	for person_id: StringName in people:
		var person: PersonState = state.staff.find_person(person_id)
		if person != null:
			_roles.append(person.role)
	for row: TeamStars.Row in _rows:
		var person: PersonState = state.staff.find_person(row.roller_id)
		_names[row.role] = "" if person == null else person.name
	var lines: Array[TeamStars.Row] = _lines()
	for index: int in _cells.size():
		_cells[index].visible = index < lines.size()
		if index >= lines.size():
			continue
		var row: TeamStars.Row = lines[index]
		var help: String = (
			tr(&"TEAM_STARS_HELP_UNKNOWN_COUNT").format({"count": _unknown})
			if row == null
			else help_text(row, _names[row.role])
		)
		_set_help(_cells[index], help)
	_set_help(_line_cell, BringsBackText.help(_roles))
	_resize()
	queue_redraw()


## Every row of the team, drawn or not, in TeamStars order.
func get_rows() -> Array[TeamStars.Row]:
	return _rows


## The rows drawn: the categories known on the destination, then the Medic's.
func get_shown_rows() -> Array[TeamStars.Row]:
	return _shown


## How many categories fold into the "Unknown threats" line; 0 hides it.
func unknown_count() -> int:
	return _unknown


## The Brings back line shown.
func brings_back() -> String:
	return BringsBackText.line(_roles)


## The hover texts of the rows with a red lamp, in order.
func weak_lines() -> Array[String]:
	var lines: Array[String] = []
	for row: TeamStars.Row in _shown:
		if row.is_weak():
			var roller_name: String = _names.get(row.role, "")
			lines.append(help_text(row, roller_name))
	return lines


## The hover text of [param row], rolled by [param roller_name]: who rolls it (or that nobody
## can), the threat known here, and the lamp's warning.
func help_text(row: TeamStars.Row, roller_name: String) -> String:
	if row.is_passive():
		return tr(&"TEAM_STARS_HELP_MEDICAL")
	var lines: PackedStringArray = []
	if row.roller_id.is_empty():
		var role_text: String = PersonnelText.role_name(row.role).to_lower()
		lines.append(tr(&"STATION_WEAK_ROLE").format({"role": role_text}))
	else:
		var text: String = tr(&"TEAM_STARS_HELP_ROLLER").format(
			{"name": roller_name, "rank": row.skill}
		)
		if row.backups > 0:
			text += " " + tr(&"TEAM_STARS_HELP_BACKUPS").format({"count": row.backups})
		lines.append(text)
	if row.known.confidence == WorldReport.Confidence.NONE:
		lines.append(tr(&"TEAM_STARS_HELP_UNKNOWN"))
	else:
		var knowledge: String = tr(WorldReport.CONFIDENCE_KEYS[row.known.confidence]).to_lower()
		lines.append(
			tr(&"TEAM_STARS_HELP_KNOWN").format({"level": level_text(row), "knowledge": knowledge})
		)
	if row.has_lamp():
		lines.append(tr(&"TEAM_STARS_HELP_LAMP"))
	return "\n".join(lines)


## The known threat of [param row] in short: "—", "?" (a hint with no range), "MOD" or
## "LOW–MOD".
func level_text(row: TeamStars.Row) -> String:
	if row.known.confidence == WorldReport.Confidence.NONE:
		return RecordValues.UNKNOWN_TEXT
	if not row.known.is_known():
		return tr(&"TEAM_STARS_LEVEL_UNCLEAR")
	var low: String = tr(_level_key(row.known.low))
	if row.known.high == row.known.low:
		return low
	return "%s–%s" % [low, tr(_level_key(row.known.high))]


func _draw() -> void:
	var y: float = 0.0
	for row: TeamStars.Row in _lines():
		if row != null:
			_draw_row(row, Vector2(0, y))
		else:
			var label: RefText = RefText.make(RefText.LABEL, 12, GREY, 1.0)
			label.draw(self, Vector2(0, y), tr(&"TEAM_STARS_UNKNOWN").to_upper())
			var count: RefText = RefText.make(RefText.LABEL_MEDIUM, 12, GREY, 0.5)
			count.draw(self, Vector2(LEVEL_X, y), str(_unknown))
		y += ROW_HEIGHT
	var text: String = brings_back()
	var line: RefText = MissionSheetPaint.fitted(
		RefText.LABEL_MEDIUM, 13, Color8(70, 66, 52), 0.5, text, WIDTH
	)
	line.draw(self, Vector2(0, y + 3.0), text)


func _draw_row(row: TeamStars.Row, origin: Vector2) -> void:
	var lit: Color = PurposeLook.colour(PurposeRules.of_role(row.role))
	var ink: Color = lit if row.is_purpose else RefPaint.INK
	var label: RefText = RefText.make(RefText.LABEL, 12, ink, 1.0)
	label.draw(self, origin, tr(row.check_key).to_upper())
	if not row.is_passive():
		var known_ink: Color = GREY if not row.known.is_known() else RefPaint.INK
		var level: RefText = RefText.make(RefText.LABEL_MEDIUM, 12, known_ink, 0.5)
		level.draw(self, origin + Vector2(LEVEL_X, 0), level_text(row))
	if row.has_lamp():
		draw_circle(origin + Vector2(LAMP_X, 7.5), LAMP_RADIUS, RefPaint.RED)
		draw_arc(origin + Vector2(LAMP_X, 7.5), LAMP_RADIUS, 0, TAU, 16, RefPaint.RED.darkened(0.4))
	var fill: Color = lit if row.is_purpose else RefPaint.INK
	for star: int in 5:
		var centre: Vector2 = origin + Vector2(STARS_X + star * (STAR + STAR_GAP) + STAR / 2, 7)
		var amount: float = clampf(row.stars - star, 0.0, 1.0)
		_draw_star(centre, amount, fill)


## One star at [param centre]: full, or an empty outline.
func _draw_star(centre: Vector2, amount: float, ink: Color) -> void:
	var points: PackedVector2Array = star_points(centre, STAR / 2)
	if amount >= 1.0:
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


static func _level_key(level: int) -> StringName:
	var keys: Array[StringName] = [
		&"TEAM_STARS_LEVEL_NONE",
		&"TEAM_STARS_LEVEL_LOW",
		&"TEAM_STARS_LEVEL_MODERATE",
		&"TEAM_STARS_LEVEL_HIGH",
	]
	return keys[clampi(level, 0, keys.size() - 1)]


func _resize() -> void:
	var height: float = maxi(_lines().size(), 1) * ROW_HEIGHT + LINE_HEIGHT
	_line_cell.position = Vector2(0, maxi(_lines().size(), 1) * ROW_HEIGHT)
	custom_minimum_size = Vector2(WIDTH, height)
	size = custom_minimum_size


## The lines drawn above Brings back, in order: the known categories, null for the Unknown
## threats line (with any unknown), then the Medic's row.
func _lines() -> Array[TeamStars.Row]:
	var lines: Array[TeamStars.Row] = []
	for row: TeamStars.Row in _shown:
		if not row.is_passive():
			lines.append(row)
	if _unknown > 0:
		lines.append(null)
	for row: TeamStars.Row in _shown:
		if row.is_passive():
			lines.append(row)
	return lines


func _set_help(cell: Control, text: String) -> void:
	var card: HoverCard = cell.get_meta(&"card") if cell.has_meta(&"card") else null
	if card == null:
		cell.set_meta(&"card", HoverCard.attach(cell, text))
	else:
		card.set_text(text)
