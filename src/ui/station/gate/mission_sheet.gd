class_name MissionSheet
extends PaperCard
## The mission sheet (interface-reference.md section 5, mission_sheet; M9,
## docs/content/m9-expeditions-first.md section 3): paper, 336 x 352, opened above the send rail
## clear of the Ring by TEAM, **empty**. The title and the purpose the leader sets; the team as four
## 68 x 68 places (five with Expedition training), leader first (tap one to take that person off);
## everyone free as small faces below (tap to add, the first added leads; tap a picked one again to
## make them leader); for a Salvage the target as small keys (or Search); the days, and the GO
## hazard key (160 x 68), which submits SendTeamCommand (or OrderMissionCommand from a closed gate).
## A refusal shows as a warning icon beside the team with the reason on its hover card. M9-05 gives
## it its final look (leader plate, purpose stamp).
## Bible: docs/content/m9-expeditions-first.md sections 2, 3 and 5

## GO sent the team (or, from a mission order, was accepted).
signal sent

## Sheet size, in pixels.
const SIZE: Vector2 = Vector2(336, 352)

var _simulation: Simulation = null
var _draft: ExpeditionPlanDraft = null
var _order_address: GateAddress = null
var _free: HFlowContainer = HFlowContainer.new()
var _targets: HBoxContainer = HBoxContainer.new()
var _faces: HBoxContainer = HBoxContainer.new()
var _warning: IconKey = IconKey.new()
var _go: BigKey = BigKey.new()
var _body: Control = Control.new()


func _ready() -> void:
	super()
	z_index = 6
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	custom_minimum_size = SIZE
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.draw.connect(_draw_paper)
	add_child(_body)
	var rows: Dictionary[Container, Vector2] = {
		_faces: Vector2(16, 84), _free: Vector2(16, 160), _targets: Vector2(130, 222)
	}
	for row: Container in rows:
		row.add_theme_constant_override(&"separation", 10)
		row.position = rows[row]
		_body.add_child(row)
	_free.add_theme_constant_override(&"h_separation", 6)
	_free.add_theme_constant_override(&"v_separation", 6)
	_free.custom_minimum_size = Vector2(SIZE.x - 32, 0)
	_warning.name = "Warning"
	_warning.icon_id = &"threat"
	_warning.look = IconKey.Look.PAPER
	_warning.position = Vector2(SIZE.x - 232, SIZE.y - 74)
	_body.add_child(_warning)
	_warning.custom_minimum_size = Vector2(44, 44)
	_go.name = "Go"
	_go.text = "HW_KEY_GO"
	_go.key_style = BigKey.KeyStyle.HAZARD
	_go.label_size = 36
	_go.activated.connect(go)
	_body.add_child(_go)
	_go.custom_minimum_size = Vector2.ZERO
	_go.position = Vector2(SIZE.x - 176, SIZE.y - 84)
	_go.size = Vector2(160, 68)
	hide()


func _draw_paper() -> void:
	RefPaint.paper(_body, Rect2(Vector2.ZERO, SIZE), Color(0, 0, 0, 0))
	if _draft == null or _simulation == null:
		return
	var world: String = AddressBookText.name_of_world(_draft.world_id, _simulation.state)
	var title: String = tr(&"STATION_MISSION_TITLE").format({"world": world.to_upper()})
	RefText.make(RefText.LABEL, 26, RefPaint.INK, 3.0).draw(_body, Vector2(16, 14), title)
	var purpose: int = _draft.purpose(_simulation.state)
	var stamp: String = tr("STATION_MISSION_KEY_" + PurposeRules.name_of(purpose).to_upper())
	RefText.make(RefText.LABEL, 22, RefPaint.RED, 2.0).draw(_body, Vector2(16, 50), stamp)
	var days: String = str(PurposeRules.days(purpose, _draft.long_stay))
	RefText.make(RefText.MONO_BOLD, 44, RefPaint.INK).draw(_body, Vector2(16, 262), days, "lm")
	var unit: RefText = RefText.make(RefText.LABEL, 18, Color8(90, 84, 66), 2.0)
	unit.draw(_body, Vector2(52, 266), tr(&"STATION_DAYS"), "lm")


## Reads [param simulation].
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	hide()


## Opens the sheet for [param world], empty. With [param order_address] GO orders the
## mission from a closed gate (dial, send, close) instead of sending through the open one.
func open_for(world: StringName, order_address: GateAddress = null) -> void:
	if _simulation == null:
		return
	_order_address = order_address
	_draft = ExpeditionPlanDraft.for_world(world)
	show()
	_render()
	_go.grab_focus.call_deferred()


## Closes the sheet without sending (Esc, (B), the wormhole closing, the alien panel).
func close() -> void:
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## True when the sheet orders a mission from a closed gate (not a send through the open one).
func is_order() -> bool:
	return _order_address != null


## The draft shown.
func get_draft() -> ExpeditionPlanDraft:
	return _draft


## Adds [param person_id] to the team, or takes them off when picked (the first picked leads).
func pick(person_id: StringName) -> void:
	_draft.toggle(person_id, OfficePerks.team_size(_simulation.state))
	_render()


## Makes [param person_id] (picked) the leader.
func make_leader(person_id: StringName) -> void:
	_draft.make_leader(person_id)
	_render()


## Chooses the Salvage target [param target] (&"" to search).
func choose_target(target: StringName) -> void:
	_draft.choose_target(target)
	_render()


## The reason GO is refused now, or &"".
func reason() -> StringName:
	if _draft == null:
		return &"no_plan"
	var state: GameState = _simulation.state
	if _order_address != null:
		var error: StringName = _draft.error(state)
		if error != &"":
			return error
		return MissionOrderRules.refusal(state, _order_address, false)
	if state.gate.connected_world_id != _draft.world_id:
		return ExpeditionRules.NO_WORMHOLE
	return ExpeditionRules.send_error(state, _draft.to_pick())


## GO: sends the team through the open wormhole (or orders the mission).
func go() -> void:
	if _simulation == null or _draft == null:
		return
	var result: CommandResult = null
	if _order_address != null:
		result = _simulation.submit(
			OrderMissionCommand.create(_order_address, _draft.world_id, _draft.to_pick())
		)
	else:
		result = _simulation.submit(SendTeamCommand.create(_draft.to_pick()))
	if not result.is_ok:
		_show_reason(result.error_code)
		return
	hide()
	sent.emit()


func _render() -> void:
	if _draft == null:
		return
	_render_targets()
	_render_faces()
	_render_free()
	var why: StringName = reason()
	_show_reason(why)
	_body.queue_redraw()


func _render_targets() -> void:
	_clear(_targets)
	var salvage: bool = _draft.purpose(_simulation.state) == ExpeditionState.Purpose.SALVAGE
	_targets.visible = salvage
	if not salvage:
		return
	var search: IconKey = _key(_targets, &"eye", "STATION_MISSION_SEARCH")
	search.custom_minimum_size = Vector2(44, 44)
	var searching: bool = _draft.target_id.is_empty()
	search.set_state(IconKey.KeyState.ACTIVE if searching else IconKey.KeyState.READY)
	search.pressed.connect(choose_target.bind(&""))
	for target: WorldTarget in ExpeditionPlanDraft.targets(_simulation.state, _draft.world_id):
		var key: IconKey = _key(_targets, &"base", String(target.name_key))
		key.custom_minimum_size = Vector2(44, 44)
		key.set_state(
			IconKey.KeyState.ACTIVE if target.id == _draft.target_id else IconKey.KeyState.READY
		)
		key.pressed.connect(choose_target.bind(target.id))


func _render_faces() -> void:
	_clear(_faces)
	var places: int = OfficePerks.team_size(_simulation.state)
	for i: int in places:
		var face: FaceTile = FaceTile.new()
		face.name = "Face_%d" % i
		face.custom_minimum_size = Vector2(68, 68) if places <= 4 else Vector2(56, 56)
		var person_id: StringName = _draft.people[i] if i < _draft.people.size() else &""
		face.show_person(_simulation.state.staff.find_person(person_id))
		if not person_id.is_empty():
			face.pressed.connect(pick.bind(person_id))
		_faces.add_child(face)


func _render_free() -> void:
	_clear(_free)
	for person: PersonState in ExpeditionRules.free_people(_simulation.state):
		var face: FaceTile = FaceTile.new()
		face.name = "Free_" + String(person.id)
		face.custom_minimum_size = Vector2(34, 34)
		face.show_person(person)
		var picked: bool = person.id in _draft.people
		face.modulate = Color(1, 1, 1, 0.45) if picked else Color.WHITE
		face.pressed.connect(make_leader.bind(person.id) if picked else pick.bind(person.id))
		_free.add_child(face)


func _show_reason(code: StringName) -> void:
	_warning.visible = code != &""
	_go.disabled = code != &""
	if code != &"":
		_warning.set_help(String(SendRailRules.reason_key(code)))


func _key(row: HBoxContainer, icon: StringName, help: String) -> IconKey:
	var key: IconKey = IconKey.new()
	key.icon_id = icon
	key.look = IconKey.Look.PAPER
	key.label_size = 16
	row.add_child(key)
	key.custom_minimum_size = Vector2(96, 78)
	key.set_help(help)
	return key


static func _clear(row: Container) -> void:
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()
