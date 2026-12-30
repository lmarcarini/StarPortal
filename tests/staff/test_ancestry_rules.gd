## Tests of AncestryRules: which peoples someone's family is from, and what follows from it.
## Bible: docs/content/portraits.md
extends GdUnitTestSuite

const ROLLS: int = 3000


func _rng(seed_value: int = 42) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _share_named(surname: String, people: String) -> float:
	var rng: RandomNumberGenerator = _rng()
	var found: int = 0
	for _i: int in ROLLS:
		found += 1 if AncestryRules.draw(rng, surname)[0] == people else 0
	return float(found) / ROLLS


func test_every_people_has_whole_weights() -> void:
	for people: String in AncestryRules.PEOPLES:
		var own: Dictionary = AncestryRules.PEOPLES[people]
		var skin: Array = own["skin"]
		var hair: Array = own["hair"]
		var eyes: Array = own["eyes"]
		assert_int(skin.size()).is_equal(AppearanceRules.SKIN_TONES)
		assert_int(hair.size()).is_equal(AppearanceRules.NATURAL_HAIR_COLOURS)
		assert_int(eyes.size()).is_equal(AppearanceRules.EYE_COLOURS)


func test_about_a_third_have_a_mixed_family() -> void:
	var rng: RandomNumberGenerator = _rng()
	var mixed: int = 0
	for _i: int in ROLLS:
		var family: Array[String] = AncestryRules.draw(rng)
		mixed += 1 if family[0] != family[1] else 0
	assert_float(float(mixed) / ROLLS).is_between(0.3, 0.45)


func test_telling_surnames_mostly_say_the_family_and_others_do_not() -> void:
	assert_float(_share_named("Dr Kenji Arai", "japanese")).is_greater(0.8)
	assert_float(_share_named("Dr Ana Ferreira", "japanese")).is_less(0.2)
	assert_str(AncestryRules.people_of("Dr Ana Ferreira")).is_empty()


func test_parents_of_different_colours_have_children_between_them() -> void:
	var tones: Array[int] = AncestryRules.weights(["irish", "west_african"], "skin")
	var middle: int = tones[1] + tones[2] + tones[3]
	assert_int(middle).is_greater(tones[0] + tones[4] + tones[5])


func test_rare_colours_of_eyes_and_hair_stay_possible() -> void:
	for people: String in AncestryRules.PEOPLES:
		for trait_name: String in ["hair", "eyes"]:
			for weight: int in AncestryRules.weights([people, people], trait_name):
				assert_int(weight).is_greater(0)


func test_a_record_from_an_older_save_gets_one_family_for_good() -> void:
	var record: Dictionary = AppearanceRules.roll_seeded("Dr Ana Ferreira", "science")
	record.erase("ancestry")
	record.erase("ancestry_two")
	assert_array(AppearanceRules.validate(record)).is_empty()
	var family: Array[String] = AncestryRules.peoples(record)
	assert_bool(AncestryRules.PEOPLES.has(family[0])).is_true()
	assert_array(AncestryRules.peoples(record.duplicate())).is_equal(family)


func test_curls_are_seldom_among_the_straight_haired() -> void:
	var people: int = 0
	var curly: int = 0
	for index: int in ROLLS:
		var record: Dictionary = AppearanceRules.roll_seeded("hair %d Tanaka" % index, "office")
		if record["ancestry"] == "japanese" and record["ancestry_two"] == "japanese":
			people += 1
			curly += 1 if record["hair"] == "curly" else 0
	assert_int(people).is_greater(300)
	assert_float(float(curly) / people).is_less(0.06)
