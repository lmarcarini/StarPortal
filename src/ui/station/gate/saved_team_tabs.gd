class_name SavedTeamTabs
extends Control
## The saved teams as folder tabs standing 28 px above the top edge of the mission sheet (card
## #587, docs/content/m9-expeditions-first.md section 10). Up to SavedTeamRules.MAX_SAVED tabs,
## oldest on the left, each with a band in the leader's purpose colour, the leader's surname
## and, when not everyone is free, free over team size in amber (0 free dims the tab and it
## cannot load). The tab whose people and kits equal the draft looks pressed. A hover or focus
## card lists the members in saved order with their state, then the kits. A small x shows on
## hover or focus (gamepad X): the first press turns the tab red with FORGET?, a second within
## three seconds forgets it, anything else cancels. Loading only asks: the sheet fills its draft.
## Bible: docs/content/m9-expeditions-first.md section 10

## A tab with someone free was pressed.
signal load_requested(leader_id: StringName)
## A tab's forget was confirmed.
signal forget_requested(leader_id: StringName)

## Tab size and the gap between tabs, in pixels.
const TAB_SIZE: Vector2 = Vector2(60, 28)
const GAP: float = 4.0
## Seconds a first forget press waits for the second.
const CONFIRM_SECONDS: float = 3.0
const _AMBER: Color = Color8(190, 112, 10)
const _RED: Color = Color8(170, 36, 28)


## One tab.
class Tab:
	extends Button
	## The first forget press was confirmed.
	signal forget_pressed(leader: StringName)

	## The leader this tab loads.
	var leader_id: StringName = &""
	## The leader's surname, the people free and the team size.
	var surname: String = ""
	var free: int = 0
	var count: int = 0
	## The band colour (the leader's purpose).
	var band: Color = Color.WHITE
	## True when the draft equals this team.
	var matches: bool = false
	## True after a first forget press.
	var confirming: bool = false
	var _card: HoverCard = null
	var _cross: Button = Button.new()
	var _timer: Timer = Timer.new()

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = TAB_SIZE
		size = TAB_SIZE
		for box: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
			add_theme_stylebox_override(box, StyleBoxEmpty.new())

	func _ready() -> void:
		_card = HoverCard.attach(self, "SAVED_TEAM_LOAD_HELP")
		_cross.name = "Cross"
		_cross.flat = true
		_cross.focus_mode = Control.FOCUS_NONE
		_cross.position = Vector2(TAB_SIZE.x - 16.0, 3.0)
		_cross.custom_minimum_size = Vector2(14, 14)
		_cross.size = Vector2(14, 14)
		_cross.visible = false
		_cross.pressed.connect(request_forget)
		_cross.mouse_entered.connect(_refresh_cross)
		_cross.mouse_exited.connect(_refresh_cross)
		add_child(_cross)
		_timer.one_shot = true
		_timer.wait_time = CONFIRM_SECONDS
		_timer.timeout.connect(cancel_forget)
		add_child(_timer)
		for signal_name: Signal in [mouse_entered, mouse_exited, focus_entered]:
			signal_name.connect(_refresh_cross)
		focus_exited.connect(cancel_forget)

	## Sets the hover card's text.
	func set_card(text: String) -> void:
		if _card != null:
			_card.set_text(text)

	## The first press asks FORGET?, a second one forgets.
	func request_forget() -> void:
		if confirming:
			cancel_forget()
			forget_pressed.emit(leader_id)
			return
		confirming = true
		_timer.start()
		_refresh_cross()
		queue_redraw()

	## Takes the FORGET? question back.
	func cancel_forget() -> void:
		if not confirming:
			return
		confirming = false
		_timer.stop()
		_refresh_cross()
		queue_redraw()

	## True when the tab can load (someone is free).
	func can_load() -> bool:
		return free > 0

	func _refresh_cross() -> void:
		if _cross == null:
			return
		var over: bool = get_global_rect().has_point(get_global_mouse_position())
		_cross.visible = over or has_focus() or _cross.is_hovered()
		queue_redraw()

	func _draw() -> void:
		var rect: Rect2 = Rect2(Vector2.ZERO, size)
		var alpha: float = 1.0 if can_load() else 0.45
		var fill: Color = Color8(250, 246, 232) if matches else Color8(222, 214, 190)
		if confirming:
			fill = Color8(232, 150, 140)
		draw_rect(rect, Color(fill, alpha))
		draw_rect(rect, Color(Color8(120, 112, 90), alpha), false, 1.0)
		draw_rect(Rect2(0, 0, size.x, 5), Color(band, alpha))
		if not matches:
			draw_rect(Rect2(0, 5, size.x, 1), Color(0, 0, 0, 0.25 * alpha))
		_draw_words(alpha)
		if has_focus():
			RefPaint.outline(self, rect.grow(2.0), RefPaint.AMBER_HI, 2.0)

	func _draw_words(alpha: float) -> void:
		var ink: Color = Color(RefPaint.INK, alpha)
		if confirming:
			var ask: String = tr(&"SAVED_TEAM_FORGET")
			MissionSheetPaint.fitted(RefText.LABEL, 11, _RED, 1.0, ask, size.x - 6).draw(
				self, Vector2(size.x * 0.5, 22), ask, "ms"
			)
			return
		var name_style: RefText = MissionSheetPaint.fitted(
			RefText.LABEL, 12, ink, 1.0, surname, size.x - 8
		)
		name_style.draw(self, Vector2(size.x * 0.5, 17), surname, "ms")
		if free < count:
			var text: String = "%d/%d" % [free, count]
			RefText.make(RefText.LABEL, 10, _AMBER, 1.0).draw(
				self, Vector2(size.x * 0.5, 27), text, "ms"
			)


var _tabs: Array[Tab] = []


## Shows the saved teams of [param state] for [param pick]: tabs kept (focus too) while the
## leaders stay the same, rebuilt when they change. Cancels any FORGET? question.
func show_teams(state: GameState, pick: TeamPick) -> void:
	var teams: Array[SavedTeam] = state.staff.saved_teams
	if not _same_leaders(teams):
		_rebuild(teams)
	for index: int in teams.size():
		_configure(_tabs[index], state, teams[index], pick)


## The tabs, oldest first.
func get_tabs() -> Array[Tab]:
	return _tabs


## The tab of [param leader_id], or null.
func tab_of(leader_id: StringName) -> Tab:
	for tab: Tab in _tabs:
		if tab.leader_id == leader_id:
			return tab
	return null


## The leader's surname: the last word of the name.
static func surname(person: PersonState) -> String:
	if person == null:
		return ""
	var words: PackedStringArray = person.name.split(" ", false)
	return words[words.size() - 1] if not words.is_empty() else person.name


## The state of [param person_id] as a word: free, on Team N, injured or off base
## ([param code] is ExpeditionRules.person_error()).
static func reason_text(state: GameState, person_id: StringName, code: StringName) -> String:
	match code:
		&"":
			return TranslationServer.translate(&"SAVED_TEAM_FREE")
		StaffRules.ON_EXPEDITION:
			var number: int = SavedTeamRules.team_number_of(state, person_id)
			var text: String = TranslationServer.translate(&"SAVED_TEAM_ON_TEAM")
			return text.format({"n": number})
		ExpeditionRules.MEMBER_INJURED:
			return TranslationServer.translate(&"SAVED_TEAM_INJURED")
	return TranslationServer.translate(&"SAVED_TEAM_OFF_BASE")


## The hover card text of [param saved]: a line per person in saved order, then the kits.
static func card_text(state: GameState, saved: SavedTeam) -> String:
	var lines: PackedStringArray = []
	for person_id: StringName in saved.ids():
		var person: PersonState = state.staff.find_person(person_id)
		var name: String = person.name if person != null else String(person_id)
		if person_id == saved.leader_id:
			name += " (%s)" % TranslationServer.translate(&"SAVED_TEAM_LEADER").to_lower()
		var code: StringName = ExpeditionRules.person_error(state, person_id)
		lines.append("%s · %s" % [name, reason_text(state, person_id, code)])
	var kits: PackedStringArray = []
	for kit_id: StringName in saved.loadout:
		kits.append(TranslationServer.translate(LoadoutRules.name_key(kit_id)))
	if not kits.is_empty():
		lines.append(", ".join(kits))
	return "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventJoypadButton
	if not is_visible_in_tree() or button == null or not button.pressed:
		return
	if button.button_index != JOY_BUTTON_X:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is Tab:
		(focused as Tab).request_forget()
		get_viewport().set_input_as_handled()


func _same_leaders(teams: Array[SavedTeam]) -> bool:
	if teams.size() != _tabs.size():
		return false
	for index: int in teams.size():
		if teams[index].leader_id != _tabs[index].leader_id:
			return false
	return true


func _rebuild(teams: Array[SavedTeam]) -> void:
	for tab: Tab in _tabs:
		remove_child(tab)
		tab.queue_free()
	_tabs.clear()
	for index: int in teams.size():
		var tab: Tab = Tab.new()
		tab.name = "Tab_%d" % index
		tab.leader_id = teams[index].leader_id
		tab.position = Vector2(index * (TAB_SIZE.x + GAP), 0)
		tab.pressed.connect(_on_pressed.bind(tab))
		tab.forget_pressed.connect(forget_requested.emit)
		add_child(tab)
		_tabs.append(tab)


func _configure(tab: Tab, state: GameState, saved: SavedTeam, pick: TeamPick) -> void:
	var leader: PersonState = state.staff.find_person(saved.leader_id)
	tab.cancel_forget()
	tab.surname = surname(leader)
	tab.free = SavedTeamRules.free_count(state, saved)
	tab.count = saved.ids().size()
	tab.band = (
		PurposeLook.colour(PurposeRules.of_role(leader.role)) if leader != null else Color.GRAY
	)
	tab.matches = SavedTeamRules.equals(saved, pick)
	tab.set_card(card_text(state, saved))
	tab.queue_redraw()


func _on_pressed(tab: Tab) -> void:
	if tab.confirming:
		tab.cancel_forget()
		return
	if tab.can_load():
		load_requested.emit(tab.leader_id)
