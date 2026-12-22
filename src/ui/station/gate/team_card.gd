class_name TeamCard
extends Button
## The team in the field (interface-reference.md section 5, team_card): a paper card with a strip
## in the purpose colour (amber with no team), the team, purpose and world (24), the member faces
## (52 x 52, 44 for a team of five), the leader's first, framed in the purpose colour over a brass
## chevron tab (M9-07), a ring clock of the time left and the due date; the hover card gives
## what the base last heard. Hidden while no team is out, unless a team report waits: then the
## card names the report and opens it. With several teams out (M10-04) it shows the team on the
## Ring's world, else the one picked on the TeamStrip above it, else the first in the queue.
## Bible: docs/content/interface-reference.md section 5; m10-many-teams.md section 3

## Card size, in pixels.
const SIZE: Vector2 = Vector2(368, 148)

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
	_card.set_text(
		tr(&"STATION_TEAM_HEARD").format(
			{
				"world": AddressBookText.name_of_world(plan.world_id, _simulation.state),
				"days": plan.heard_days,
				"of": plan.days(),
				"heard": heard
			}
		)
	)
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
	var title: RefText = RefText.make(RefText.LABEL, 24, RefPaint.INK, 2.0)
	if not plan.is_out():
		title.draw(self, Vector2(22, 14), tr(&"STATION_TEAM_REPORT_WAITING"))
		RefIcons.draw(self, &"list", Rect2(size.x - 80, 44, 56, 56), RefPaint.INK)
		return
	var words: String = TeamCardText.title(_simulation.state, plan)
	title = MissionSheetPaint.fitted(RefText.LABEL, 24, RefPaint.INK, 2.0, words, size.x - 72)
	title.draw(self, Vector2(22, 14), words)
	var ids: Array[StringName] = plan.member_ids()
	var step: float = 62.0 if ids.size() <= 4 else 50.0
	var side: float = 52.0 if ids.size() <= 4 else 44.0
	for i: int in ids.size():
		var person: PersonState = _simulation.state.staff.find_person(ids[i])
		FaceTile.draw_face(self, Rect2(22 + i * step, 52, side, side), person)
	if not ids.is_empty():
		draw_rect(Rect2(22, 52, side, side).grow(2.0), PurposeLook.colour(plan.purpose), false, 2.0)
		MissionSheetPaint.leader_tab(self, Rect2(22, 52 + side + 3, side, 10))
	var c: Vector2 = Vector2(size.x - 54, 78)
	draw_arc(c, 31.0, 0, TAU, 48, Color8(160, 150, 125), 6.0, true)
	draw_arc(c, 31.0, -PI / 2, -PI / 2 + TAU * time_left(), 48, Color8(150, 96, 22), 6.0, true)
	var left: RefText = RefText.make(RefText.MONO_BOLD, 15, RefPaint.INK)
	left.draw(self, c, TeamCardText.time_left(_simulation.state, plan), "mm")
	var due: RefText = RefText.make(RefText.LABEL_MEDIUM, 16, Color8(90, 84, 66), 1.0)
	due.draw(self, Vector2(22, size.y - 14), TeamCardText.due(plan), "ls")
	if plan.mode == ExpeditionState.Mode.MISSING:
		RefIcons.draw(self, &"threat", Rect2(size.x - 40, 10, 24, 24), RefPaint.RED)
