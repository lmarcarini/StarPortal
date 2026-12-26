## The galaxy made ahead on another thread is the one the game would make, and goes only to the
## game it was made for.
## Bible: docs/bible/technical-architecture.md#signals-and-scenes
extends GdUnitTestSuite

const SEED: int = 77


func _addresses(galaxy: GalaxyCatalogue) -> Array[String]:
	var found: Array[String] = []
	for world: WorldRecord in galaxy.all_worlds():
		found.append("%s %s" % [world.id, world.position_ly])
	return found


func test_it_is_the_galaxy_the_game_would_make() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var ahead: GalaxyCatalogue = await GalaxyAhead.make(SEED, defs, get_tree())
	var made: GalaxyCatalogue = GameSetup.build_galaxy(SEED, defs)
	assert_array(_addresses(ahead)).is_equal(_addresses(made))


func test_setup_takes_the_galaxy_it_is_given() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var state := GameState.new_game(5, Registry.balance())
	var galaxy: GalaxyCatalogue = GameSetup.build_galaxy(state.worlds.galaxy_seed, defs)
	assert_bool(GameSetup.build(state, defs, galaxy).is_ok).is_true()
	assert_object(state.galaxy).is_same(galaxy)


func test_only_the_game_it_was_made_for_takes_it_once() -> void:
	var galaxy: GalaxyCatalogue = GameSetup.build_galaxy(SEED, GameDefs.from_registry(Registry))
	GameStart.galaxy = galaxy
	GameStart.galaxy_seed = SEED
	assert_object(GameStart.take_galaxy(SEED + 1)).is_null()
	GameStart.galaxy = galaxy
	assert_object(GameStart.take_galaxy(SEED)).is_same(galaxy)
	assert_object(GameStart.take_galaxy(SEED)).is_null()
