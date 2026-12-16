extends GdUnitTestSuite
## LeanRules (owner decision 2026-12-16, docs/content/m26-staff-and-money.md section 2): Base
## adds a skill point to room work, Field to expedition checks; saves keep it.


func _person(lean: StringName, skill: int = 3) -> PersonState:
	var person := PersonState.new()
	person.skill = skill
	person.lean = lean
	return person


func test_base_counts_one_more_in_room_work() -> void:
	assert_int(LeanRules.room_skill(_person(LeanRules.BASE))).is_equal(4)
	assert_int(LeanRules.room_skill(_person(LeanRules.FIELD))).is_equal(3)
	assert_int(LeanRules.room_skill(_person(&""))).is_equal(3)


func test_field_counts_one_more_in_expedition_checks() -> void:
	assert_int(InjuryRules.check_skill(_person(LeanRules.FIELD))).is_equal(4)
	assert_int(InjuryRules.check_skill(_person(LeanRules.BASE))).is_equal(3)
	var hurt: PersonState = _person(LeanRules.FIELD)
	hurt.injury = PersonState.Injury.SERIOUS
	assert_int(InjuryRules.check_skill(hurt)).is_equal(1)


func test_base_soldier_hits_harder() -> void:
	assert_float(CombatRules.soldier_attack(_person(LeanRules.BASE, 2))).is_equal(2.5)
	assert_float(CombatRules.soldier_attack(_person(LeanRules.FIELD, 2))).is_equal(2.0)


func test_lean_from_name_is_stable_and_known() -> void:
	var lean: StringName = LeanRules.for_name("Dr Ana Ferreira")
	assert_bool(lean in LeanRules.ALL).is_true()
	assert_str(LeanRules.for_name("Dr Ana Ferreira")).is_equal(lean)


func test_saved_lean_is_optional_and_checked() -> void:
	var person: PersonState = _person(LeanRules.FIELD)
	person.id = &"person_1"
	person.name = "Test"
	person.role = &"role_scientist"
	person.appearance = AppearanceRules.roll_seeded(
		"Test", AppearanceRules.field_for_role(person.role), "male"
	)
	var data: Dictionary = person.to_dict()
	assert_str(str(data["lean"])).is_equal("field")
	assert_array(PersonState.validate_dict(data)).is_empty()
	assert_str(PersonState.from_dict(data).lean).is_equal(LeanRules.FIELD)
	data["lean"] = "sideways"
	assert_array(PersonState.validate_dict(data)).is_not_empty()
	data.erase("lean")
	assert_array(PersonState.validate_dict(data)).is_empty()
	assert_bool(_person(&"").to_dict().has("lean")).is_false()


func test_hire_keeps_the_candidates_lean() -> void:
	var game: GameState = ConstructionFixture.state()
	var candidate: CandidateState = game.recruitment.candidates[0]
	assert_str(candidate.lean).is_equal(LeanRules.BASE)
	assert_bool(CandidateState.from_dict(candidate.to_dict()).lean == LeanRules.BASE).is_true()
	game.budget.funds_k = 10000
	var result: CommandResult = ConstructionFixture.run(game, HireCommand.create(candidate.id))
	assert_bool(result.is_ok).is_true()
	assert_str(game.staff.people.back().lean).is_equal(LeanRules.BASE)
