class_name MissionSheet
extends PaperCard
## The mission sheet (interface-reference.md section 5; M9-05, docs/content/m9-expeditions-first.md
## sections 2, 3 and 5; M18-06, m18-simple-record.md section 6): paper, 336 x 620, opened above
## the send rail clear of the Ring by TEAM, **empty**. Top: the title (the location's name or
## address code) and the purpose stamp (it re-stamps with a thump when the leader changes), and
## the Drone line with the threat level. The team: the leader's place over the brass LEADER plate,
## then the other places (four, five with Expedition training). Pressing a place opens the
## person picker beside the sheet (PersonPicker); dragging a face onto another place swaps the
## two (the leader's included); gamepad A opens the picker, Y then Y on a second place swaps.
## Folder tabs above the paper hold the saved teams, and the SAVE TEAM key beside the places saves
## one (card #587: SavedTeamTabs, SavedTeamKey; a load fills the draft, never sends). Then the
## Salvage targets by name (SalvageTargetRow) or Search, the Hazards (TeamStarsPanel: the team's
## stars, no lamps), Will study (WillStudyRow), the loadout slip on the left edge (LoadoutPanel,
## M13-02; GO warns once before an Extreme condition would turn the team back, or before people
## leave their posts: LeavePostsSlip), and the GO hazard key, which submits SendTeamCommand (or
## OrderMissionCommand from a closed gate). A refusal shows beside GO. M16-07: adding someone
## submits MUSTER (they walk to the Gate Room), taking them off or closing without GO submits
## RELEASE (SheetMuster), and the GO key's caption shows who is on the way.
## Bible: docs/content/m9-expeditions-first.md sections 2, 3, 5 and 10; m10-many-teams.md
## section 4; m18-simple-record.md section 6

## GO sent the team (or, from a mission order, was accepted).
signal sent

## Sheet size, in pixels.
const SIZE: Vector2 = Vector2(336, 620)
## The stamp, the leader's place and plate, and the other places' area.
const STAMP_RECT: Rect2 = Rect2(16, 50, 304, 46)
const LEADER_RECT: Rect2 = Rect2(16, 132, 84, 84)
const PLATE_RECT: Rect2 = Rect2(16, 222, 84, 20)
const OTHERS_RECT: Rect2 = Rect2(112, 142, 208, 64)
## The saved-team tabs (they stand above the paper) and the SAVE TEAM key.
const TABS_POS: Vector2 = Vector2(10, -28)
const SAVE_KEY_POS: Vector2 = Vector2(112, 214)
## Top of the target row and of the Hazards.
const LOWER_TOP: float = 262.0

var _simulation: Simulation = null
var _draft: ExpeditionPlanDraft = null
var _order_address: GateAddress = null
var _thump: StampThump = StampThump.new()
var _targets: SalvageTargetRow = SalvageTargetRow.new()
var _places: Control = Control.new()
var _stars: TeamStarsPanel = TeamStarsPanel.new()
var _study: WillStudyRow = WillStudyRow.new()
var _picker: PersonPicker = PersonPicker.new()
## The place Y marked for a swap; -1 with none.
var _swap_from: int = -1
var _warning: IconKey = IconKey.new()
var _go: BigKey = BigKey.new()
var _loadout: LoadoutPanel = LoadoutPanel.new()
var _posts: LeavePostsSlip = LeavePostsSlip.new()
var _tabs: SavedTeamTabs = SavedTeamTabs.new()
var _save_key: SavedTeamKey = SavedTeamKey.new()
var _warned: bool = false
var _caption_tick: int = -1
var _body: Control = Control.new()
var _days_help: StampDaysHelp = StampDaysHelp.new()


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
	_body.add_child(_days_help)
	_targets.name = "SalvageTargets"
	_targets.position = Vector2(16, LOWER_TOP)
	_targets.target_chosen.connect(choose_target)
	_body.add_child(_targets)
	_stars.name = "TeamStars"
	_stars.position = Vector2(16, LOWER_TOP + 4.0)
	_body.add_child(_stars)
	_study.name = "WillStudy"
	_body.add_child(_study)
	_picker.name = "PersonPicker"
	_picker.person_chosen.connect(_place)
	_picker.take_off_requested.connect(_take_off)
	_body.add_child(_picker)
	_loadout.name = "Loadout"
	_loadout.position = Vector2(-LoadoutPanel.WIDTH - 6.0, 40.0)
	_loadout.kit_toggled.connect(toggle_kit)
	_body.add_child(_loadout)
	_body.add_child(_posts)
	_tabs.name = "SavedTeams"
	_tabs.position = TABS_POS
	_tabs.load_requested.connect(_load_saved_team)
	_tabs.forget_requested.connect(_forget_saved_team)
	_body.add_child(_tabs)
	_save_key.name = "SaveTeam"
	_save_key.position = SAVE_KEY_POS
	_save_key.save_pressed.connect(_save_team)
	_body.add_child(_save_key)
	# Last, so it covers the loadout slip when it stands on the left.
	_body.move_child(_picker, -1)
	_build_keys()
	hide()


func _build_keys() -> void:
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
		MissionSheetPaint.page(_body, _simulation.state, _draft, _thump.scale)
		MissionSheetPaint.swap_mark(_body, _places, _swap_from)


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
	_thump.reset()
	_swap_from = -1
	_picker.close()
	show()
	_render()
	_go.grab_focus.call_deferred()


## Closes the sheet without sending (Esc, (B), the wormhole closing, the alien panel).
func close() -> void:
	if visible and _draft != null and _simulation != null:
		SheetMuster.release_all(_simulation, _draft.people)
	_picker.close()
	_swap_from = -1
	hide()


func _process(_delta: float) -> void:
	if not visible or _draft == null or _simulation == null:
		return
	var tick: int = _simulation.state.clock.tick
	if tick != _caption_tick:
		_caption_tick = tick
		_show_reason(reason())
		_go.caption = SheetMuster.caption(_simulation.state, _draft.people)
	_days_help.show_for(get_purpose())
	_picker.stand_beside(self, SIZE.x)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		if _picker.visible:
			_picker.close()
		else:
			close()
		get_viewport().set_input_as_handled()
		return
	var button := event as InputEventJoypadButton
	if button != null and button.pressed and button.button_index == JOY_BUTTON_Y:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused is FaceTile and focused.has_meta(&"slot"):
			var slot: int = focused.get_meta(&"slot")
			_mark_swap(slot)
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


## The Hazards (the team's stars).
func get_stars() -> TeamStarsPanel:
	return _stars


## The Will study row.
func get_will_study() -> WillStudyRow:
	return _study


## The person picker.
func get_picker() -> PersonPicker:
	return _picker


## Opens the person picker for place [param slot].
func open_picker(slot: int) -> void:
	_swap_from = -1
	_picker.stand_beside(self, SIZE.x)
	_picker.open_for(_simulation.state, _draft, slot)


## Puts [param person_id] in place [param slot] (a person on the team swaps) and closes the
## picker.
func _place(slot: int, person_id: StringName) -> void:
	var before: Array[StringName] = _draft.people.duplicate()
	_draft.place(slot, person_id, OfficePerks.team_size(_simulation.state))
	SheetMuster.sync(_simulation, before, _draft.people)
	_picker.close()
	_render()


## Takes the holder of place [param slot] off the team and closes the picker.
func _take_off(slot: int) -> void:
	if slot < 0 or slot >= _draft.people.size():
		return
	pick(_draft.people[slot])
	_picker.close()


## Swaps the people in places [param a] and [param b] (a drag, or Y then Y).
func swap(a: int, b: int) -> void:
	_draft.swap(a, b)
	_swap_from = -1
	_render()


## Gamepad Y on place [param slot]: marks it, or swaps it with the place marked before.
func _mark_swap(slot: int) -> void:
	if _swap_from < 0:
		_swap_from = slot
		_body.queue_redraw()
		return
	swap(_swap_from, slot)


## Adds [param person_id] to the team, or takes them off when picked (the first picked leads).
func pick(person_id: StringName) -> void:
	var before: Array[StringName] = _draft.people.duplicate()
	_draft.toggle(person_id, OfficePerks.team_size(_simulation.state))
	SheetMuster.sync(_simulation, before, _draft.people)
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
## (the target stays), and names who was left out. Nothing is sent.
func _load_saved_team(leader_id: StringName) -> void:
	var saved: SavedTeam = SavedTeamRules.find(_simulation.state, leader_id)
	if saved == null:
		return
	var before: Array[StringName] = _draft.people.duplicate()
	var loaded: SavedTeamRules.Loaded = SavedTeamRules.load_team(_simulation.state, saved)
	_draft.load_team(loaded)
	SheetMuster.sync(_simulation, before, _draft.people)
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
	if not _warned and reason().is_empty():
		var leaves: bool = _posts.warn(_simulation.state, _draft.people)
		if leaves or _loadout.has_extreme_warning():
			_warned = true
			_picker.close()
			_loadout.show_loadout(_simulation.state, _draft, true)
			return
	var command: Command = SendTeamCommand.create(_draft.to_pick())
	if _order_address != null:
		command = OrderMissionCommand.create(_order_address, _draft.world_id, _draft.to_pick())
	var result: CommandResult = _simulation.submit(command)
	if not result.is_ok:
		_show_reason(result.error_code)
		return
	hide()
	sent.emit()


func _render() -> void:
	if _draft == null:
		return
	_draft.pack_kits(_simulation.state)
	MissionSheetPlaces.fill(_places, _simulation.state, _draft, [open_picker, swap])
	_render_lower()
	_tabs.show_teams(_simulation.state, _draft.to_pick())
	_save_key.show_pick(_simulation.state, _draft.to_pick())
	_warned = false
	_posts.hide()
	_loadout.show_loadout(_simulation.state, _draft, false)
	_show_reason(reason())
	_go.caption = SheetMuster.caption(_simulation.state, _draft.people)
	_thump.show_purpose(self, get_purpose(), _body.queue_redraw)
	_body.queue_redraw()


func _render_lower() -> void:
	_targets.clear()
	var salvage: bool = get_purpose() == ExpeditionState.Purpose.SALVAGE
	_targets.visible = salvage
	if salvage:
		_targets.show_targets(_simulation.state, _draft)
	_stars.position.y = LOWER_TOP + 4.0 + (_targets.lines_height() + 4.0 if salvage else 0.0)
	_stars.show_team(_simulation.state, _draft.people)
	_study.position = Vector2(16, _stars.position.y + _stars.size.y + 8.0)
	_study.show_team(_simulation.state, _draft.people, get_purpose(), _draft.world_id)
	if _picker.visible:
		_picker.refresh()


func _show_reason(code: StringName) -> void:
	_warning.visible = code != &""
	_go.disabled = code != &""
	if code != &"":
		_warning.set_help(String(SendRailRules.reason_key(code)))
