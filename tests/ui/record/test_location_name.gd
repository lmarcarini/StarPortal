## Tests for LocationName: a location is the player's name for it, else "Unnamed location" and
## its address code; never the internal name (a WorldDef name key or a designation); home keeps
## its name; AddressBookText.name_of_world reads the same.
## Bible: docs/content/m19-factions-and-log.md section 2
extends GdUnitTestSuite

const SILL: StringName = &"world_sill"

var _state: GameState = null


func before_test() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var built: Result = GameSetup.build_new(ClassicStart.new_game(20261220, defs.balance), defs)
	var simulation: Simulation = built.value
	_state = simulation.state


func test_unnamed_location_shows_the_code() -> void:
	var code: String = AddressCode.of_world(SILL, _state)
	assert_str(LocationName.of(SILL, _state)).is_equal("Unnamed location " + code)
	assert_str(LocationName.with_code(SILL, _state)).is_equal("Unnamed location " + code)


func test_named_location_shows_the_players_name() -> void:
	_state.worlds.names[SILL] = "Verdant"
	var code: String = AddressCode.of_world(SILL, _state)
	assert_str(LocationName.of(SILL, _state)).is_equal("Verdant")
	assert_str(LocationName.with_code(SILL, _state)).is_equal("Verdant (%s)" % code)


func test_the_internal_name_is_never_shown() -> void:
	for world: WorldRecord in _state.galaxy.all_worlds():
		if world.id == _state.galaxy.home().id:
			continue
		var shown: String = AddressBookText.name_of_world(world.id, _state)
		var def: WorldDef = Registry.get_def(world.id) as WorldDef
		if def != null and not def.name_key.is_empty():
			assert_str(shown).not_contains(tr(def.name_key))
		if not world.designation.is_empty():
			assert_str(shown).not_contains(world.designation)


func test_home_keeps_its_name() -> void:
	var home: StringName = _state.galaxy.home().id
	assert_str(LocationName.of(home, _state)).is_equal("CAIRN")


func test_tokens_in_authored_text_become_the_players_name_or_the_code() -> void:
	var code: String = AddressCode.of_world(&"world_lintel", _state)
	var filled: String = LocationName.fill("World dossier: {@world_lintel}", _state)
	assert_str(filled).is_equal("World dossier: " + code)
	_state.worlds.names[&"world_lintel"] = "Verdant"
	filled = LocationName.fill("World dossier: {@world_lintel}", _state)
	assert_str(filled).is_equal("World dossier: Verdant")
	assert_str(LocationName.fill("No token here.", _state)).is_equal("No token here.")
