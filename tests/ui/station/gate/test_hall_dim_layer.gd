## Tests for HallDimLayer: the Gate hall is dark with no plant running (M14-01).
## Bible: docs/content/location-record.md section 1
extends GdUnitTestSuite


func test_dim_follows_supply() -> void:
	assert_float(HallDimLayer.dim_for(0.0)).is_equal(HallDimLayer.DARK)
	assert_float(HallDimLayer.dim_for(30.0)).is_equal(0.0)


func test_fresh_base_is_dark_until_the_plant_is_switched_on() -> void:
	var balance: BalanceConfig = Registry.balance()
	var game: GameState = GameState.new_game(5, balance)
	GameSetup.build_new(game, GameDefs.from_registry(Registry))
	assert_float(PowerRules.supply_mw(game)).is_equal(0.0)
	var plant: RoomState = PowerFixture.first_room(game, &"room_power_plant")
	plant.powered_on = true
	assert_float(PowerRules.supply_mw(game)).is_equal(35.0)
