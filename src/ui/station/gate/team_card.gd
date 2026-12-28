class_name TeamCard
extends Button
## The team in the field (interface-reference.md section 5, ring_gate_team): a paper card with a
## strip in the purpose colour (amber with no team), the team and world, the purpose under them,
## the member faces (52 x 52, 44 for a team of five), the leader's first, framed in the purpose
## colour over a brass chevron tab (M9-07), and a ring clock of the time left; the hover card gives
## what the base last heard and the due date. With the Health tracker (S24) each face has a lamp of
## its condition, live, and a team that is cut off shows the red mark before it is missing.
## Hidden while no team is out, unless a team report waits: then the card names the report and
## opens it. With several teams out (M10-04) it shows the team on the Ring's world, else the one
## picked on the TeamStrip above it, else the first in the queue.
## Bible: docs/content/interface-reference.md section 5; m10-many-teams.md section 3

## Card size, in pixels.
const SIZE: Vector2 = Vector2(392, 138)
## Where the faces stand, and the quieter ink.
const FACES: Vector2 = Vector2(22, 60)
const _QUIET: Color = Color8(92, 82, 60)
## The health lamp of each PersonState.Injury: none, light, serious, critical, dead.
const _LAMPS: Array[Color] = [
	Color8(110, 190, 90),
	Color8(240, 170, 50),
	Color8(220, 50, 40),
	Color8(220, 50, 40),
	Color8(70, 66, 60),
]

## True while a team report waits to be read (the card then shows a report icon; pressing
## it opens the report).
var report_waiting: bool = false

var _simulation: Simulation = null
var _card: HoverCard = null
var _strip: TeamStrip = TeamStrip.new()
var _picked: int = 0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	RefKeyLook.clear_boxes(self)


func _ready() -> void:
	custom_minimum_size = SIZE
	_card = HoverCard.attach(self, " ")
	_strip.name = "TeamStrip"
	_strip.position = Vector2(0, -TeamStrip.TAB.y - 6)
	_strip.team_picked.connect(pick)
	add_child(_strip)


## Reads [param simulation].
func setup(simulation: Simulation) -> void:
	_simulation = simulation


## The team the card shows: the team on the Ring's world, else the one picked on the strip,
## else the focus team (the first away in the queue). Not out when no team is.
func shown_team() -> ExpeditionState:
	var state: GameState = _simulation.state
	if state.gate.mode == GateState.RingMode.LOCKED:
		var there: ExpeditionState = state.expeditions.at_world(state.gate.connected_world_id)
		if there != null:
			return there
	var picked: ExpeditionState = state.expeditions.numbered(_picked)
	return picked if picked != null else state.expedition


## Shows team [param number] (from the strip).
func pick(number: int) -> void:
	_picked = number
	queue_redraw()


## The strip of team tabs.
func get_strip() -> TeamStrip:
	return _strip


## Share of the trip left, 0 to 1.
func time_left() -> float:
	var plan: ExpeditionState = shown_team()
	var due: int = TeamContactRules.due_tick_of(plan)
	var span: float = float(maxi(1, due - plan.departed_tick))
	return clampf(float(due - _simulation.state.clock.tick) / span, 0.0, 1.0)


func _process(_delta: float) -> void:
	if _simulation == null:
		return
	var plan: ExpeditionState = shown_team()
	visible = plan.is_out() or report_waiting
	_strip.show_teams(_simulation.state.expeditions.teams(), plan.number)
	if not plan.is_out():
		_card.set_text("HW_ICON_OFFICE")
		queue_redraw()
		return
	var heard: String = GateRoomFormat.date_time(plan.heard_tick) if plan.heard_tick >= 0 else "—"
	var last: String = tr(&"STATION_TEAM_HEARD").format(
		{
			"world": AddressBookText.name_of_world(plan.world_id, _simulation.state),
			"days": plan.heard_days,
			"of": plan.days(),
			"heard": heard
		}
	)
	var lines: PackedStringArray = [last, TeamCardText.due(plan)]
	var health: String = TeamCardText.health(_simulation.state, plan)
	if not health.is_empty():
		lines.append(health)
	_card.set_text("\n".join(lines))
	queue_redraw()


func _draw() -> void:
	if _simulation == null or not visible:
		return
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	var plan: ExpeditionState = shown_team()
	var strip: Color = PurposeLook.colour(plan.purpose) if plan.is_out() else RefPaint.AMBER
	RefPaint.paper(self, rect, strip)
	if has_focus(true):
		RefPaint.outline(self, rect.grow(3.0), RefPaint.AMBER, 2.0)
	if plan.is_out():
		_draw_team(plan)
		return
	var title: RefText = RefText.make(RefText.LABEL, 25, RefPaint.INK)
	title.draw(self, Vector2(22, size.y * 0.5), tr(&"STATION_TEAM_REPORT_WAITING"), "lm")
	RefIcons.draw(self, &"list", Rect2(size.x - 84, size.y * 0.5 - 28, 56, 56), RefPaint.INK)


func _draw_team(plan: ExpeditionState) -> void:
	var missing: bool = plan.mode == ExpeditionState.Mode.MISSING
	missing = missing or TeamHealth.in_trouble(_simulation.state, plan)
	var room: float = size.x - (72.0 if missing else 40.0)
	var words: String = TeamCardText.title(_simulation.state, plan)
	var title: RefText = RefText.make(RefText.LABEL, 25, RefPaint.INK)
	title = RefFit.shrunk(title, words, room, 18)
	title.draw(self, Vector2(22, 20), RefFit.clipped(title, words, room), "lm")
	var small: RefText = RefText.make(RefText.LABEL_MEDIUM, 17, _QUIET)
	small.draw(self, Vector2(22, 42), TeamCardText.mission(plan), "lm")
	if missing:
		RefIcons.draw(self, &"threat", Rect2(size.x - 38, 10, 24, 24), RefPaint.RED)
	_draw_faces(plan)
	var c: Vector2 = Vector2(size.x - 54, 86)
	draw_arc(c, 35.0, 0, TAU, 48, Color8(160, 150, 125), 6.0, true)
	draw_arc(c, 35.0, -PI / 2, -PI / 2 + TAU * time_left(), 48, Color8(150, 96, 22), 6.0, true)
	var left: String = TeamCardText.time_left(_simulation.state, plan)
	var clock: RefText = RefText.make(RefText.LABEL, 21, RefPaint.INK)
	RefFit.shrunk(clock, left, 56.0, 13).draw(self, c, left, "mm")


func _draw_faces(plan: ExpeditionState) -> void:
	var ids: Array[StringName] = plan.member_ids()
	var step: float = 62.0 if ids.size() <= 4 else 50.0
	var side: float = 52.0 if ids.size() <= 4 else 44.0
	var state: GameState = _simulation.state
	for i: int in ids.size():
		var person: PersonState = state.staff.find_person(ids[i])
		var face := Rect2(FACES + Vector2(i * step, 0), Vector2(side, side))
		FaceTile.draw_face(self, face, person, TeamHealth.shows_injury(state, person))
		if person != null and TeamHealth.tracks(state):
			if person.injury == PersonState.Injury.DEAD:
				draw_rect(face, Color(0, 0, 0, 0.65))
			if person.injury == PersonState.Injury.CRITICAL:
				draw_circle(face.end - Vector2(9, 9), 10.0, _LAMPS[person.injury])
			draw_circle(face.end - Vector2(9, 9), 7.0, RefPaint.INK)
			draw_circle(face.end - Vector2(9, 9), 5.0, _LAMPS[person.injury])
	if ids.is_empty():
		return
	var leader: Rect2 = Rect2(FACES, Vector2(side, side))
	draw_rect(leader.grow(2.0), PurposeLook.colour(plan.purpose), false, 2.0)
	MissionSheetPaint.leader_tab(self, Rect2(FACES.x, leader.end.y + 3, side, 10))
