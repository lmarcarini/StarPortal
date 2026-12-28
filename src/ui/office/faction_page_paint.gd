class_name FactionPagePaint
extends RefCounted
## The pages inside the Factions folder (M19-04): the tab of a faction, the left page (seal,
## name and kind, standing scale, temperament, what the standing means, the heading of their
## locations) and the right page (open requests, dealings). Drawing only; the words come from
## FactionFolderRules and the translation keys.
## Bible: docs/content/m19-factions-and-log.md section 3

## The standing steps' colours, Hostile to Allied.
const STEP_COLOURS: Array[Color] = [
	Color8(168, 40, 32),
	Color8(190, 110, 40),
	Color8(110, 100, 86),
	Color8(40, 110, 60),
	Color8(40, 80, 150)
]
const LINE_PITCH: float = 30.0
const _MARGIN: Vector2 = Vector2(16, 18)
const _PAD: float = 18.0


## The inner width of one page of [param folder].
static func page_width(folder: Rect2) -> float:
	return folder.size.x * 0.5 - 24.0 - _PAD * 2.0


## The left page's sheet of [param folder].
static func left_sheet(folder: Rect2) -> Rect2:
	return Rect2(
		folder.position + _MARGIN, Vector2(folder.size.x * 0.5 - 24.0, folder.size.y - 36.0)
	)


## The right page's sheet of [param folder].
static func right_sheet(folder: Rect2) -> Rect2:
	var left: Rect2 = left_sheet(folder)
	return Rect2(Vector2(folder.position.x + folder.size.x * 0.5 + 8.0, left.position.y), left.size)


## Where the first location row of [param faction_id] starts (under its heading).
static func locations_top(folder: Rect2, state: GameState, faction_id: StringName) -> Vector2:
	var sheet: Rect2 = left_sheet(folder)
	return Vector2(
		sheet.position.x + _PAD,
		_means_top(sheet, state, faction_id) + _means_height(state, faction_id) + 44.0
	)


## Draws the tab of [param faction_id] in [param rect], raised when [param open].
static func tab(
	item: CanvasItem, rect: Rect2, state: GameState, faction_id: StringName, open: bool
) -> void:
	var def: FactionDef = state.faction_defs.get(faction_id)
	var shown: Rect2 = (
		rect if open else Rect2(rect.position + Vector2(0, 8), rect.size - Vector2(0, 8))
	)
	DeskPaint.sheet(item, shown, DeskPaint.MANILA if open else Color8(176, 148, 98))
	if def == null:
		return
	item.draw_rect(Rect2(shown.position + Vector2(14, 15), Vector2(14, 14)), def.accent)
	RefFit.draw_name(
		item,
		shown.position + Vector2(38, 23),
		RefText.make(RefText.LABEL, 18, DeskPaint.INK, 2.0),
		_tr(def.name_key).to_upper(),
		shown.size.x - 44.0
	)


## Draws the left page of [param faction_id].
static func left(item: CanvasItem, folder: Rect2, state: GameState, faction_id: StringName) -> void:
	var sheet: Rect2 = left_sheet(folder)
	DeskPaint.sheet(item, sheet)
	var def: FactionDef = state.faction_defs.get(faction_id)
	if def == null:
		return
	var x: float = sheet.position.x + _PAD
	_seal(item, sheet.position + Vector2(70, 76), def)
	RefText.make(RefText.MONO_BOLD, 32, DeskPaint.INK).draw(
		item, sheet.position + Vector2(140, 60), _tr(def.name_key).to_upper(), "lm"
	)
	RefText.make(RefText.LABEL_MEDIUM, 18, DeskPaint.INK_DIM, 2.0).draw(
		item, sheet.position + Vector2(140, 96), _tr(FactionFolderRules.kind_key(def)), "lm"
	)
	item.draw_line(
		Vector2(x, sheet.position.y + 140),
		Vector2(sheet.end.x - _PAD, sheet.position.y + 140),
		DeskPaint.INK,
		2.0
	)
	_heading(item, Vector2(x, sheet.position.y + 166), &"FACTION_HEADING_STANDING")
	_scale(
		item,
		Rect2(x, sheet.position.y + 190, page_width(folder), 14),
		FactionRules.attitude(state, faction_id)
	)
	_heading(item, Vector2(x, sheet.position.y + 262), &"FACTION_HEADING_TEMPERAMENT")
	_temperament(item, Vector2(x, sheet.position.y + 292), def)
	var means_top: float = _means_top(sheet, state, faction_id)
	_heading(item, Vector2(x, means_top - 30), &"FACTION_HEADING_MEANS")
	_lines(item, Vector2(x, means_top), FactionFolderRules.standing_lines(state, faction_id))
	var rows_top: float = locations_top(folder, state, faction_id).y
	_heading(item, Vector2(x, rows_top - 22), &"FACTION_HEADING_LOCATIONS")
	var ids: Array[StringName] = FactionFolderRules.locations(state, faction_id)
	if ids.is_empty():
		RefText.make(RefText.MONO, 18, DeskPaint.INK_DIM).draw(
			item, Vector2(x, rows_top + 16), _tr(&"FACTION_NO_LOCATIONS"), "lm"
		)
	for i: int in ids.size():
		_location_row(
			item,
			Vector2(x, rows_top + i * FactionsFolder.ROW_HEIGHT),
			page_width(folder),
			state,
			ids[i]
		)


## Draws the right page of [param faction_id].
static func right(
	item: CanvasItem, folder: Rect2, state: GameState, faction_id: StringName
) -> void:
	var sheet: Rect2 = right_sheet(folder)
	DeskPaint.sheet(item, sheet)
	var x: float = sheet.position.x + _PAD
	var width: float = page_width(folder)
	var y: float = sheet.position.y + 36.0
	RefText.make(RefText.LABEL, 22, DeskPaint.INK, 3.0).draw(
		item, Vector2(x, y), _tr(&"FACTION_HEADING_REQUESTS"), "lm"
	)
	y += 30.0
	var requests: Array[RequestRecord] = FactionFolderRules.open_requests(state, faction_id)
	if requests.is_empty():
		RefText.make(RefText.MONO, 18, DeskPaint.INK_DIM).draw(
			item, Vector2(x, y + 12), _tr(&"FACTION_NO_REQUESTS"), "lm"
		)
		y += 30.0
	for record: RequestRecord in requests:
		_request_card(item, Rect2(x, y, width, 44), state, record, faction_id)
		y += 54.0
	y += 14.0
	item.draw_line(Vector2(x, y), Vector2(x + width, y), DeskPaint.INK, 2.0)
	y += 30.0
	RefText.make(RefText.LABEL, 22, DeskPaint.INK, 3.0).draw(
		item, Vector2(x, y), _tr(&"FACTION_HEADING_DEALINGS"), "lm"
	)
	y += 36.0
	var dealings: Array[FactionFolderRules.Dealing] = FactionFolderRules.dealings(state, faction_id)
	if dealings.is_empty():
		RefText.make(RefText.MONO, 18, DeskPaint.INK_DIM).draw(
			item, Vector2(x, y), _tr(&"FACTION_NO_DEALINGS"), "lm"
		)
	for dealing: FactionFolderRules.Dealing in dealings:
		if y > sheet.end.y - 44.0:
			break
		_dealing(item, Vector2(x, y), width, dealing)
		y += 58.0


static func _means_top(sheet: Rect2, state: GameState, faction_id: StringName) -> float:
	var def: FactionDef = state.faction_defs.get(faction_id)
	var traits: int = 1 if def == null else maxi(1, def.traits.size())
	return sheet.position.y + 292.0 + traits * 34.0 + 50.0


static func _means_height(state: GameState, faction_id: StringName) -> float:
	return maxf(1.0, FactionFolderRules.standing_lines(state, faction_id).size()) * LINE_PITCH


static func _heading(item: CanvasItem, pos: Vector2, key: StringName) -> void:
	RefText.make(RefText.LABEL_MEDIUM, 17, DeskPaint.INK_DIM, 3.0).draw(item, pos, _tr(key), "lm")


static func _seal(item: CanvasItem, center: Vector2, def: FactionDef) -> void:
	item.draw_arc(center, 50.0, 0.0, TAU, 48, def.accent, 4.0)
	item.draw_arc(center, 42.0, 0.0, TAU, 48, def.accent, 2.0)
	for i: int in 16:
		var angle: float = i * TAU / 16.0
		var dir: Vector2 = Vector2.from_angle(angle)
		item.draw_line(center + dir * 45.0, center + dir * 49.0, def.accent, 2.0)
	var initial: String = _tr(def.name_key).trim_prefix("The ").left(1).to_upper()
	RefText.make(RefText.LABEL, 52, def.accent).draw(item, center + Vector2(0, 2), initial, "mm")


static func _scale(item: CanvasItem, bar: Rect2, step: int) -> void:
	var segment: float = bar.size.x / FactionDef.STEP_COUNT
	for i: int in FactionDef.STEP_COUNT:
		var rect: Rect2 = Rect2(
			bar.position + Vector2(i * segment + 2, 0), Vector2(segment - 4, bar.size.y)
		)
		var colour: Color = STEP_COLOURS[i]
		item.draw_rect(rect, colour if i == step else Color(colour, 0.3))
		var style: RefText = RefText.make(
			RefText.LABEL if i == step else RefText.LABEL_MEDIUM,
			17,
			colour if i == step else DeskPaint.INK_DIM,
			1.0
		)
		var word: String = _tr(FactionRules.ATTITUDE_KEYS[i]).to_upper()
		RefFit.shrunk(style, word, segment - 10.0, 11).draw(
			item, rect.get_center() + Vector2(0, 26), word, "mm"
		)
	var center: Vector2 = bar.position + Vector2(step * segment + segment * 0.5, 18)
	_ring(item, center, Vector2(segment * 0.5 + 2, 30), Color8(60, 60, 70))


static func _ring(item: CanvasItem, center: Vector2, radii: Vector2, colour: Color) -> void:
	var points: PackedVector2Array = []
	for i: int in 41:
		var angle: float = i * TAU / 40.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	item.draw_polyline(points, colour, 2.0, true)


static func _temperament(item: CanvasItem, pos: Vector2, def: FactionDef) -> void:
	if def.traits.is_empty():
		RefText.make(RefText.MONO, 18, DeskPaint.INK_DIM).draw(
			item, pos, _tr(&"FACTION_TRAIT_NONE"), "lm"
		)
		return
	for i: int in def.traits.size():
		var key: StringName = FactionFolderRules.TRAIT_KEYS[def.traits[i]]
		var y: float = pos.y + i * 34.0
		var tag: Rect2 = Rect2(pos.x, y - 15, 136, 30)
		item.draw_rect(tag, def.accent, false, 2.0)
		RefText.make(RefText.LABEL, 16, DeskPaint.INK, 2.0).draw(
			item, tag.get_center() + Vector2(0, 1), _tr(key), "mm"
		)
		RefText.make(RefText.MONO, 17, DeskPaint.INK).draw(
			item, Vector2(pos.x + 150, y), _tr(StringName(String(key) + "_LINE")), "lm"
		)


static func _lines(item: CanvasItem, pos: Vector2, lines: Array[FactionFolderRules.Line]) -> void:
	if lines.is_empty():
		RefText.make(RefText.MONO, 18, DeskPaint.INK_DIM).draw(
			item, pos, _tr(&"FACTION_MEANS_NOTHING"), "lm"
		)
	for i: int in lines.size():
		var y: float = pos.y + i * LINE_PITCH
		var ink: Color = DeskPaint.INK_GREEN if lines[i].ticked else DeskPaint.INK_RED
		_mark(item, Vector2(pos.x + 8, y), lines[i].ticked, ink)
		(
			RefText
			. make(RefText.MONO, 18, DeskPaint.INK if lines[i].ticked else DeskPaint.INK_DIM)
			. draw(item, Vector2(pos.x + 28, y), lines[i].text, "lm")
		)


static func _mark(item: CanvasItem, center: Vector2, ticked: bool, ink: Color) -> void:
	if ticked:
		item.draw_polyline(
			[center + Vector2(-7, 0), center + Vector2(-2, 6), center + Vector2(8, -7)], ink, 3.0
		)
		return
	item.draw_line(center + Vector2(-6, -6), center + Vector2(6, 6), ink, 3.0)
	item.draw_line(center + Vector2(-6, 6), center + Vector2(6, -6), ink, 3.0)


static func _location_row(
	item: CanvasItem, pos: Vector2, width: float, state: GameState, world_id: StringName
) -> void:
	item.draw_rect(Rect2(pos + Vector2(0, 3), Vector2(56, 34)), DeskPaint.INK, false, 1.0)
	var given: String = LocationName.given_name(world_id, state)
	var shown: String = given if not given.is_empty() else _tr(WorldNames.DEFAULT_KEY)
	(
		RefText
		. make(RefText.MONO_BOLD, 18, DeskPaint.INK if not given.is_empty() else DeskPaint.INK_DIM)
		. draw(item, pos + Vector2(70, 20), shown, "lm")
	)
	var box: Rect2 = Rect2(pos.x + width - 88, pos.y + 7, 84, 26)
	item.draw_rect(box, DeskPaint.INK, false, 2.0)
	RefText.make(RefText.MONO_BOLD, 15, DeskPaint.INK).draw(
		item, box.get_center(), AddressCode.of_world(world_id, state), "mm"
	)


static func _request_card(
	item: CanvasItem, rect: Rect2, state: GameState, record: RequestRecord, faction_id: StringName
) -> void:
	var def: RequestDef = state.request_defs.get(record.request)
	var faction: FactionDef = state.faction_defs.get(faction_id)
	item.draw_rect(rect, Color8(240, 236, 220))
	item.draw_rect(rect, Color8(170, 160, 136), false, 1.0)
	item.draw_rect(
		Rect2(rect.position, Vector2(6, rect.size.y)),
		faction.accent if faction != null else DeskPaint.INK
	)
	RefText.make(RefText.MONO, 18, DeskPaint.INK).draw(
		item, rect.position + Vector2(18, 22), RequestText.title(def, record), "lm"
	)
	RefText.make(RefText.LABEL_MEDIUM, 16, DeskPaint.INK_DIM, 1.0).draw(
		item,
		Vector2(rect.end.x - 10, rect.position.y + 22),
		RequestText.status(state, def, record).to_upper(),
		"rm"
	)


static func _dealing(
	item: CanvasItem, pos: Vector2, _width: float, dealing: FactionFolderRules.Dealing
) -> void:
	var date: Dictionary = TimeMath.date_of(dealing.tick)
	var month: String = _tr(StringName("COMMAND_MONTH_%d" % date["month"])).to_upper()
	RefText.make(RefText.MONO_BOLD, 16, DeskPaint.INK_DIM).draw(
		item, pos, "%02d %s" % [date["day"], month], "lm"
	)
	RefText.make(RefText.MONO, 18, DeskPaint.INK).draw(
		item, pos + Vector2(0, 24), dealing.reason, "lm"
	)
	if dealing.delta == 0:
		return
	var ink: Color = DeskPaint.INK_GREEN if dealing.delta > 0 else DeskPaint.INK_RED
	var arrow: Vector2 = pos + Vector2(92, 0)
	var tip: float = -7.0 if dealing.delta > 0 else 7.0
	item.draw_colored_polygon(
		[arrow + Vector2(-6, -tip), arrow + Vector2(6, -tip), arrow + Vector2(0, tip)], ink
	)
	RefText.make(RefText.LABEL, 15, ink, 1.0).draw(
		item, arrow + Vector2(12, 0), _tr(FactionRules.ATTITUDE_KEYS[dealing.step]).to_upper(), "lm"
	)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
