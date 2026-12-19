## Tests for the address code (M18-04, AddressCode): letter, digit, middle dot, digit, letter;
## stable for the same key; letters never I, O or Q; from a world's address.
## Bible: docs/content/m18-simple-record.md section 2
extends GdUnitTestSuite

const DialFixture := preload("res://tests/gate/dial_fixture.gd")


func test_format_and_alphabet() -> void:
	var regex := RegEx.create_from_string("^[A-Z][0-9]·[0-9][A-Z]$")
	for index: int in 200:
		var code: String = AddressCode.of_key("key_%d" % index)
		assert_object(regex.search(code)).is_not_null()
		for bad: String in ["I", "O", "Q"]:
			assert_bool(code[0] == bad or code[4] == bad).is_false()


func test_stable_and_spread() -> void:
	assert_str(AddressCode.of_key("12-4-30-7-19-2-1")).is_equal(
		AddressCode.of_key("12-4-30-7-19-2-1")
	)
	var codes: Dictionary[String, bool] = {}
	for index: int in 100:
		codes[AddressCode.of_key("world_%d" % index)] = true
	assert_int(codes.size()).is_greater(90)
	assert_str(AddressCode.of(null)).is_empty()


func test_fnv1a_reference_values() -> void:
	assert_int(AddressCode.fnv1a("")).is_equal(0x811C9DC5)
	assert_int(AddressCode.fnv1a("a")).is_equal(0xE40C292C)


func test_of_world_uses_the_address() -> void:
	var state: GameState = DialFixture.state()
	var world: StringName = DialFixture.OPEN_ID
	var address: GateAddress = state.galaxy.address_of(world, state.galaxy.home().origin_glyph)
	assert_str(AddressCode.of_world(world, state)).is_equal(AddressCode.of(address))
	assert_str(AddressCode.of_world(&"world_nowhere", state)).is_equal(
		AddressCode.of_key("world_nowhere")
	)
