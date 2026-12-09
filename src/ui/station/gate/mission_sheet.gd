class_name MissionSheet
extends PaperCard
## The mission sheet (interface-reference.md section 5; M9-05, docs/content/m9-expeditions-first.md
## sections 2, 3 and 5): paper, 336 x 620, opened above the send rail clear of the Ring by TEAM,
## **empty**. Top: the title and the purpose stamp (it re-stamps with a thump when the leader
## changes), and what the purpose brings back. The team: the leader's place over the brass LEADER
## plate, then the other places (four, five with Expedition training); tap a place to take that
## person off. Below, everyone free as small faces: tap to add (the first added leads), tap a
## picked one to make them leader; gamepad A adds or removes, Y makes the focused person leader.
## Folder tabs above the paper hold the saved teams, and the SAVE TEAM key beside the places saves
## one (card #587: SavedTeamTabs, SavedTeamKey; a load fills the draft, never sends). Then the
## Salvage target row (SalvageTargetRow) or Search, the team's stars (TeamStarsPanel), the long
## stay (Field camp), the loadout slip on the left edge (LoadoutPanel, M13-02; GO warns once
## before an Extreme condition would turn the team back), and the GO hazard key, which submits
## SendTeamCommand (or OrderMissionCommand from a closed gate). A refusal shows beside GO.
## Bible: docs/content/m9-expeditions-first.md sections 2, 3, 5 and 10; m10-many-teams.md
## section 4; location-record.md section 3

## GO sent the team (or, from a mission order, was accepted).
signal sent

## Sheet size, in pixels.
const SIZE: Vector2 = Vector2(336, 620)
## The stamp, the leader's place and plate, and the other places' area.
const STAMP_RECT: Rect2 = Rect2(16, 50, 304, 46)
const LEADER_RECT: Rect2 = Rect2(16, 132, 84, 84)
const PLATE_RECT: Rect2 = Rect2(16, 222, 84, 20)
const OTHERS_RECT: Rect2 = Rect2(112, 142, 208, 64)
## Top of the free people's strip, of the target row and of the weak-spot lines.
const FREE_TOP: float = 262.0
## The saved-team tabs (they stand above the paper) and the SAVE TEAM key.
const TABS_POS: Vector2 = Vector2(10, -28)
const SAVE_KEY_POS: Vector2 = Vector2(112, 214)
const LOWER_TOP: float = 362.0

var _simulation: Simulation = null
var _draft: ExpeditionPlanDraft = null
var _order_address: GateAddress = null
var _purpose_shown: int = -1
var _stamp_scale: float = 1.0
var _stamp_tween: Tween = null
var _free: HFlowContainer = HFlowContainer.new()
var _targets: SalvageTargetRow = SalvageTargetRow.new()
var _places: Control = Control.new()
var _stars: TeamStarsPanel = TeamStarsPanel.new()
var _long_stay: IconKey = IconKey.new()
var _warning: IconKey = IconKey.new()
var _go: BigKey = BigKey.new()
var _loadout: LoadoutPanel = LoadoutPanel.new()
var _tabs: SavedTeamTabs = SavedTeamTabs.new()
var _save_key: SavedTeamKey = SavedTeamKey.new()
var _warned: bool = false
var _body: Control = Control.new()


func _ready() -> void:
	super()
	z_index = 6
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	custom_minimum_size = SIZE
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.draw.connect(_draw_paper)
	add_child(_body)
	_places.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_places)
	_free.position = Vector2(16, FREE_TOP + 20)
	_free.custom_minimum_size = Vector2(SIZE.x - 32, 0)
	_free.add_theme_constant_override(&"h_separation", 6)
	_free.add_theme_constant_override(&"v_separation", 6)
	_body.add_child(_free)
	_targets.position = Vector2(16, LOWER_TOP)
	_targets.target_chosen.connect(choose_target)
	_body.add_child(_targets)
	_stars.name = "TeamStars"
	_stars.position = Vector2(16, LOWER_TOP + 4.0)
	_body.add_child(_stars)
	_loadout.name = "Loadout"
	_loadout.position = Vector2(-LoadoutPanel.WIDTH - 6.0, 40.0)
	_loadout.kit_toggled.connect(toggle_kit)
	_body.add_child(_loadout)
	_tabs.name = "SavedTeams"
	_tabs.position = TABS_POS
	_tabs.load_requested.connect(_load_saved_team)
	_tabs.forget_requested.connect(_forget_saved_team)
	_body.add_child(_tabs)
	_save_key.name = "SaveTeam"
	_save_key.position = SAVE_KEY_POS
	_save_key.save_pressed.connect(_save_team)
	_body.add_child(_save_key)
	_build_keys()
	hide()


func _build_keys() -> void:
	_long_stay.name = "LongStay"
	_long_stay.icon_id = &"clock"
	_long_stay.look = IconKey.Look.PAPER
	_long_stay.label = "STATION_LONG_STAY"
	_long_stay.label_size = 14
	_long_stay.set_help("STATION_LONG_STAY_HELP")
	_long_stay.pressed.connect(toggle_long_stay)
	_long_stay.position = Vector2(16, SIZE.y - 84)
	_body.add_child(_long_stay)
	_long_stay.custom_minimum_size = Vector2(68, 68)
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


func _draw_paper() -> void:
	RefPaint.paper(_body, Rect2(Vector2.ZERO, SIZE), Color(0, 0, 0, 0))
	if _draft != null and _simulation != null:
		MissionSheetPaint.page(_body, _simulation.state, _draft, _stamp_scale)


## Reads [param simulation].
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	hide()


## Opens the sheet for [param world], empty. With [param order_address] GO orders the mission
## from a closed gate (dial, send, close) instead of sending through the open one.
func open_for(world: StringName, order_address: GateAddress = null) -> void:
	if _simulation == null:
		return
	_order_address = order_address
	_draft = ExpeditionPlanDraft.for_world(world)
	_purpose_shown = -1
	show()
	_render()
	_go.grab_focus.call_deferred()


## Closes the sheet without sending (Esc, (B), the wormhole closing, the alien panel).
func close() -> void:
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
		return
	var button := event as InputEventJoypadButton
	if button != null and button.pressed and button.button_index == JOY_BUTTON_Y:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused is FaceTile and focused.has_meta(&"person_id"):
			make_leader(StringName(str(focused.get_meta(&"person_id"))))
			get_viewport().set_input_as_handled()


## True when the sheet orders a mission from a closed gate (not a send through the open one).
func is_order() -> bool:
	return _order_address != null


## The draft shown.
func get_draft() -> ExpeditionPlanDraft:
	return _draft


## The purpose the leader sets now (NONE with nobody picked).
func get_purpose() -> int:
	if _draft == null or _simulation == null:
		return ExpeditionState.Purpose.NONE
	return _draft.purpose(_simulation.state)


## The weak-spot lines (hover texts of the red NONE star rows), in order.
func get_weak_lines() -> Array[String]:
	return _stars.weak_lines()


## The team's stars panel.
func get_stars() -> TeamStarsPanel:
	return _stars


## Adds [param person_id] to the team, or takes them off when picked (the first picked leads).
func pick(person_id: StringName) -> void:
	_draft.toggle(person_id, OfficePerks.team_size(_simulation.state))
	_render()


## Makes [param person_id] (picked) the leader.
func make_leader(person_id: StringName) -> void:
	_draft.make_leader(person_id)
	_render()


## Saves the picked people and kits as a tab (or updates the team their leader leads).
func _save_team() -> void:
	_simulation.submit(SaveTeamCommand.create(_draft.to_pick()))
	_render()


## Forgets the saved team led by [param leader_id].
func _forget_saved_team(leader_id: StringName) -> void:
	_simulation.submit(ForgetTeamCommand.create(leader_id))
	_render()


## Loads the saved team led by [param leader_id] into the draft: the people free now and the kits
## (the target and the long stay stay), and names who was left out. Nothing is sent.
func _load_saved_team(leader_id: StringName) -> void:
	var saved: SavedTeam = SavedTeamRules.find(_simulation.state, leader_id)
	if saved == null:
		return
	var loaded: SavedTeamRules.Loaded = SavedTeamRules.load_team(_simulation.state, saved)
	_draft.load_team(loaded)
	_render()
	_save_key.show_left_out(_simulation.state, loaded)


## Chooses the Salvage target [param target] (&"" to search).
func choose_target(target: StringName) -> void:
	_draft.choose_target(target)
	_render()


## The loadout slip.
func get_loadout() -> LoadoutPanel:
	return _loadout


## Takes the kit [param kit_id] into the loadout, or out when chosen (at most
## LoadoutRules.max_kits()).
func toggle_kit(kit_id: StringName) -> void:
	_draft.toggle_kit(kit_id, LoadoutRules.max_kits(_simulation.state))
	_render()


## Turns the long stay (twice the days, Field camp) on or off.
func toggle_long_stay() -> void:
	if ResearchPerks.has(_simulation.state, ResearchPerks.FIELD_CAMP):
		_draft.long_stay = not _draft.long_stay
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
	if not _warned and reason().is_empty() and _loadout.has_extreme_warning():
		_render()
		_warned = true
		_loadout.show_loadout(_simulation.state, _draft, true)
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
	_render_places()
	_render_free()
	_render_lower()
	_tabs.show_teams(_simulation.state, _draft.to_pick())
	_save_key.show_pick(_simulation.state, _draft.to_pick())
	_warned = false
	_loadout.show_loadout(_simulation.state, _draft, false)
	_long_stay.visible = ResearchPerks.has(_simulation.state, ResearchPerks.FIELD_CAMP)
	_long_stay.set_state(IconKey.KeyState.ACTIVE if _draft.long_stay else IconKey.KeyState.READY)
	_show_reason(reason())
	_restamp()
	_body.queue_redraw()


## Thumps the stamp when the purpose changes (not on opening; still with reduced motion).
func _restamp() -> void:
	var purpose: int = get_purpose()
	var changed: bool = _purpose_shown >= 0 and purpose != _purpose_shown
	_purpose_shown = purpose
	if not changed or not is_inside_tree():
		return
	if _stamp_tween != null:
		_stamp_tween.kill()
	if not Settings.get_bool(&"display", &"ambient_movement"):
		_stamp_scale = 1.0
		return
	_stamp_scale = 1.18
	_stamp_tween = create_tween()
	_stamp_tween.tween_method(_set_stamp_scale, 1.18, 1.0, 0.16).set_trans(Tween.TRANS_BACK)


func _set_stamp_scale(value: float) -> void:
	_stamp_scale = value
	_body.queue_redraw()


func _render_places() -> void:
	_clear(_places)
	var count: int = OfficePerks.team_size(_simulation.state)
	var others: int = count - 1
	var side: float = minf(OTHERS_RECT.size.y, (OTHERS_RECT.size.x - (others - 1) * 8.0) / others)
	for i: int in count:
		var rect: Rect2 = LEADER_RECT
		if i > 0:
			rect = Rect2(
				OTHERS_RECT.position + Vector2((i - 1) * (side + 8.0), 0), Vector2.ONE * side
			)
		var person_id: StringName = _draft.people[i] if i < _draft.people.size() else &""
		var face: FaceTile = _face("Face_%d" % i, rect.size, person_id)
		face.position = rect.position
		_places.add_child(face)
		if not person_id.is_empty():
			face.pressed.connect(pick.bind(person_id))


func _render_free() -> void:
	_clear(_free)
	for person: PersonState in ExpeditionRules.free_people(_simulation.state):
		var face: FaceTile = _face("Free_" + String(person.id), Vector2(34, 34), person.id)
		var picked: bool = person.id in _draft.people
		face.modulate = Color(1, 1, 1, 0.45) if picked else Color.WHITE
		face.pressed.connect(make_leader.bind(person.id) if picked else pick.bind(person.id))
		_free.add_child(face)


func _render_lower() -> void:
	_targets.clear()
	var salvage: bool = get_purpose() == ExpeditionState.Purpose.SALVAGE
	_targets.visible = salvage
	if salvage:
		_targets.show_targets(_simulation.state, _draft)
	_stars.position.y = LOWER_TOP + (48.0 if salvage else 4.0)
	_stars.show_team(_simulation.state, _draft.people, _draft.world_id)


func _face(node_name: String, side: Vector2, person_id: StringName) -> FaceTile:
	var face: FaceTile = FaceTile.new()
	face.name = node_name
	face.custom_minimum_size = side
	face.size = side
	face.show_person(_simulation.state.staff.find_person(person_id))
	if not person_id.is_empty():
		face.set_meta(&"person_id", String(person_id))
	return face


func _show_reason(code: StringName) -> void:
	_warning.visible = code != &""
	_go.disabled = code != &""
	if code != &"":
		_warning.set_help(String(SendRailRules.reason_key(code)))


static func _clear(row: Control) -> void:
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()
