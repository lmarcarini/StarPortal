## Tests for the Office's Locations drawer and the folder on the desk (M18-07): the LOCATIONS
## drawer pulls out a row per known location (never home); the divider tabs count and filter
## (Not surveyed, Report due, Pinned); biome chips narrow by the biome on file; the sort switch
## orders by name; a row's pin pins the Address Book entry; a row opens the folder on the desk,
## whose tabs hold the pinned and the last opened locations (at most six).
## Bible: docs/content/m18-simple-record.md section 7
extends GdUnitTestSuite

const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"
const F := WorldReport.Fact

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


## Marks [param count] worlds known (not home) with an Address Book entry each, and returns them.
func _know_worlds(count: int) -> Array[StringName]:
	var state: GameState = _state()
	var ids: Array[StringName] = []
	for record: WorldRecord in state.galaxy.all_worlds():
		if record.id == state.galaxy.home().id or ids.size() >= count:
			continue
		state.worlds.statuses[record.id] = WorldsState.WorldStatus.PROBED
		var report := WorldReport.new()
		report.raise(F.CLIMATE, WorldReport.Confidence.FAIR, &"drone", 10 + ids.size())
		state.worlds.reports[record.id] = report
		var address: GateAddress = state.galaxy.address_of(
			record.id, state.galaxy.home().origin_glyph
		)
		var entry := AddressEntry.create(address.key(), AddressEntry.Source.DIALED, &"")
		entry.world_id = record.id
		state.address_book.entries.append(entry)
		ids.append(record.id)
	return ids


func test_the_drawer_lists_every_known_location_but_home() -> void:
	var ids: Array[StringName] = _know_worlds(3)
	_desk().cabinet.get_drawer(&"worlds").pressed.emit()
	var drawer: LocationsDrawer = _desk().locations
	assert_bool(drawer.visible).is_true()
	assert_int(drawer.get_rows().size()).is_equal(3)
	for row: LocationRow in drawer.get_rows():
		assert_bool(ids.has(row.world_id)).is_true()
		assert_str(row.get_words()[0]).is_equal("Unnamed location")
		assert_str(row.get_words()[3]).is_equal("—")
	assert_int(drawer.get_tabs()[LocationIndexRules.Filter.NOT_SURVEYED].count).is_equal(3)


func test_tabs_chips_and_sort_filter_and_order() -> void:
	var ids: Array[StringName] = _know_worlds(3)
	var state: GameState = _state()
	state.worlds.reports[ids[0]].raise(F.THREAT, WorldReport.Confidence.GOOD, &"team", 20)
	state.worlds.reports[ids[1]].raise(F.TERRAIN, WorldReport.Confidence.FAIR, &"team", 21)
	state.worlds.names[ids[2]] = "Aardvark"
	_desk().open_locations()
	var drawer: LocationsDrawer = _desk().locations
	drawer.set_filter(LocationIndexRules.Filter.NOT_SURVEYED)
	assert_int(drawer.get_rows().size()).is_equal(2)
	drawer.set_filter(LocationIndexRules.Filter.REPORT_DUE)
	assert_str(String(drawer.get_rows()[0].world_id)).is_equal(String(ids[1]))
	drawer.set_filter(LocationIndexRules.Filter.ALL)
	drawer.set_sort(LocationIndexRules.Sort.NAME)
	assert_str(String(drawer.get_rows()[0].world_id)).is_equal(String(ids[2]))
	var facts: WorldFacts = WorldFactRules.facts_for_id(state.galaxy, ids[0])
	drawer.toggle_biome(facts.biome)
	for row: LocationRow in drawer.get_rows():
		assert_int(LocationIndexRules.biome_of(state, row.world_id)).is_equal(facts.biome)
	drawer.toggle_biome(facts.biome)
	assert_int(drawer.get_rows().size()).is_equal(3)


func test_a_pin_pins_the_address_and_the_folder_tabs_follow() -> void:
	var ids: Array[StringName] = _know_worlds(3)
	_desk().open_locations()
	var drawer: LocationsDrawer = _desk().locations
	drawer.get_rows()[0].get_pin().pressed.emit()
	var pinned: StringName = drawer.get_rows()[0].world_id
	assert_bool(LocationIndexRules.is_pinned(_state(), pinned)).is_true()
	drawer.set_filter(LocationIndexRules.Filter.PINNED)
	assert_int(drawer.get_rows().size()).is_equal(1)
	var other: StringName = ids[2] if pinned != ids[2] else ids[1]
	_desk().open_record(other)
	var desk: LocationDesk = _desk().location_desk
	assert_bool(desk.visible).is_true()
	assert_bool(drawer.visible).is_false()
	var worlds: Array[StringName] = []
	for tab: FolderTab in desk.get_tabs():
		worlds.append(tab.world_id)
	assert_array(worlds).is_equal([pinned, other])
	assert_str(String(desk.get_record().get_world_id())).is_equal(String(other))


func test_at_most_six_folder_tabs() -> void:
	var recent: Array[StringName] = []
	for index: int in 9:
		recent.append(StringName("world_%d" % index))
	assert_int(LocationDesk.tab_worlds(_state(), recent).size()).is_equal(LocationDesk.MAX_TABS)
