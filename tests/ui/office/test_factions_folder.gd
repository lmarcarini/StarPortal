## Tests for the Office's Factions folder (M19-04): the FACTIONS drawer opens it on the
## Committee; a tab per faction met; the standing lines follow the rules (raids at Hostile, a
## Territorial faction's welcome from Friendly, a Receptive faction's first contact, research
## revealed by a standing); the dealings list the causes newest first with the step reached; a
## location row opens that location's folder on the desk; Esc goes back to the desk.
## Bible: docs/content/m19-factions-and-log.md section 3
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"
const KINDRED: StringName = &"faction_kindred"
const OSSAR: StringName = &"faction_ossar"

var _shell: ShellScript = null
var _runner: GdUnitSceneRunner = null
var _real_locale: String = ""


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_shell = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	_shell.new_game_seed = 6
	_runner = scene_runner(_shell)
	await _runner.await_input_processed()


func after_test() -> void:
	if is_instance_valid(_shell):
		_shell.free()
	GameStart.reset()
	TranslationServer.set_locale(_real_locale)


func _state() -> GameState:
	return SimClock.simulation.state


func _desk() -> OfficeView:
	return _shell.view_switcher.get_view(ViewSwitcher.OFFICE) as OfficeView


func _texts(lines: Array[FactionFolderRules.Line]) -> Array[String]:
	var found: Array[String] = []
	for line: FactionFolderRules.Line in lines:
		found.append(("+" if line.ticked else "-") + line.text)
	return found


func test_the_drawer_opens_the_folder_on_the_committee() -> void:
	_shell.view_switcher.show_station(&"office")
	_desk().cabinet.get_drawer(&"factions").pressed.emit()
	await _runner.await_input_processed()
	assert_bool(_desk().factions.visible).is_true()
	assert_str(String(_desk().factions.get_current())).is_equal(String(FactionRules.COMMITTEE))
	assert_int(_desk().factions.get_tabs().size()).is_equal(1)


func test_a_tab_per_faction_met() -> void:
	FactionRules.meet(_state(), KINDRED)
	FactionRules.meet(_state(), OSSAR)
	_desk().open_factions(OSSAR)
	assert_int(_desk().factions.get_tabs().size()).is_equal(3)
	assert_str(String(_desk().factions.get_current())).is_equal(String(OSSAR))
	_desk().factions.get_tabs()[1].pressed.emit()
	assert_str(String(_desk().factions.get_current())).is_equal(String(KINDRED))


func test_raids_follow_the_hostile_step() -> void:
	var state: GameState = _state()
	FactionRules.meet(state, OSSAR)
	if IncursionRules.defs_of(state, OSSAR).is_empty():
		return
	FactionRules.set_step(state, OSSAR, FactionRules.Attitude.HOSTILE, &"CAUSE_REQUEST")
	assert_array(_texts(FactionFolderRules.standing_lines(state, OSSAR))).contains(
		["-Raids on the base"]
	)
	FactionRules.set_step(state, OSSAR, FactionRules.Attitude.NEUTRAL, &"CAUSE_REQUEST")
	assert_array(_texts(FactionFolderRules.standing_lines(state, OSSAR))).contains(
		["+No raids on the base"]
	)


func test_a_receptive_faction_offers_its_first_contact_once() -> void:
	var state: GameState = _state()
	var def: FactionDef = state.faction_defs[KINDRED]
	assert_bool(def.has_trait(FactionDef.Trait.RECEPTIVE)).is_true()
	assert_array(_texts(FactionFolderRules.standing_lines(state, KINDRED))).contains(
		["+A first Contact trip wins a step"]
	)
	state.factions.contact_gained.append(KINDRED)
	assert_array(_texts(FactionFolderRules.standing_lines(state, KINDRED))).not_contains(
		["+A first Contact trip wins a step"]
	)


func test_research_lines_follow_the_standing() -> void:
	var state: GameState = _state()
	FactionRules.set_step(state, KINDRED, FactionRules.Attitude.NEUTRAL, &"CAUSE_REQUEST")
	var name: String = ResearchText.name_of(state, &"dialects_kindred")
	assert_array(_texts(FactionFolderRules.standing_lines(state, KINDRED))).contains(
		["-Research: %s (Friendly)" % name]
	)
	FactionRules.set_step(state, KINDRED, FactionRules.Attitude.FRIENDLY, &"CAUSE_REQUEST")
	assert_array(_texts(FactionFolderRules.standing_lines(state, KINDRED))).contains(
		["+Research: %s" % name]
	)


func test_dealings_newest_first_with_the_step_reached() -> void:
	var state: GameState = _state()
	FactionRules.set_step(state, KINDRED, FactionRules.Attitude.NEUTRAL, &"CAUSE_REQUEST")
	state.factions.causes.erase(KINDRED)
	FactionRules.change(state, KINDRED, 1, &"CAUSE_TEAM_CONTACT")
	FactionRules.change(state, KINDRED, -1, &"CAUSE_TEAM_TRESPASS")
	var dealings: Array[FactionFolderRules.Dealing] = FactionFolderRules.dealings(state, KINDRED)
	assert_int(dealings.size()).is_equal(2)
	assert_str(dealings[0].reason).is_equal("A team on their world uninvited")
	assert_int(dealings[0].step).is_equal(FactionRules.Attitude.NEUTRAL)
	assert_int(dealings[1].step).is_equal(FactionRules.Attitude.FRIENDLY)


func test_a_location_row_opens_its_folder() -> void:
	var state: GameState = _state()
	var held: WorldRecord = null
	for world: WorldRecord in state.galaxy.all_worlds():
		if world.controller == Act1Rules.FIRST_PEOPLE:
			held = world
			break
	assert_object(held).is_not_null()
	FactionRules.meet(state, Act1Rules.FIRST_PEOPLE)
	state.worlds.statuses[held.id] = WorldsState.WorldStatus.PROBED
	_desk().open_factions(Act1Rules.FIRST_PEOPLE)
	var rows: Array[Button] = _desk().factions.get_rows()
	assert_int(rows.size()).is_equal(1)
	rows[0].pressed.emit()
	assert_bool(_desk().factions.visible).is_false()
	assert_bool(_desk().location_desk.visible).is_true()


func test_esc_goes_back_to_the_desk() -> void:
	_shell.view_switcher.show_station(&"office")
	_desk().open_factions()
	await _runner.await_input_processed()
	_runner.simulate_action_pressed(&"ui_cancel")
	await _runner.await_input_processed()
	assert_bool(_desk().factions.visible).is_false()
	assert_bool(_desk().ledger.visible).is_true()
