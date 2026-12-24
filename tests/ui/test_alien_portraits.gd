## Tests of the other peoples' portraits (docs/content/portraits.md, "Other peoples"): every
## role and every trait draws, the same seed gives the same picture and another seed another
## one, the peoples can be told apart by outline alone, and the call window shows them.
extends GdUnitTestSuite

const SEEDS: int = 12


func before_test() -> void:
	PortraitCache.clear()


func after_test() -> void:
	PortraitCache.clear()


func test_every_role_of_every_people_draws() -> void:
	for people: String in AlienLook.ROLES:
		for role: String in AlienLook.ROLES[people]:
			var pictures: Dictionary[PackedByteArray, bool] = {}
			for i: int in SEEDS:
				var image: Image = PortraitPainter.paint(AlienLook.roll(people, role, "t-%d" % i))
				assert_int(image.get_width()).is_equal(PortraitPainter.SIZE)
				pictures[image.get_data()] = true
			assert_int(pictures.size()).override_failure_message(people + role).is_greater(
				SEEDS - 2
			)


func test_every_trait_changes_the_picture() -> void:
	for people: String in AlienLook.TRAITS:
		var base: Dictionary = AlienLook.roll(people, "", "base")
		for key: String in AlienLook.TRAITS[people]:
			var pictures: Dictionary[PackedByteArray, bool] = {}
			var options: int = AlienLook.TRAITS[people][key]
			for value: int in options:
				var record: Dictionary = base.duplicate()
				record[key] = value
				pictures[PortraitPainter.paint(record).get_data()] = true
			assert_int(pictures.size()).override_failure_message(people + "/" + key).is_equal(
				options
			)


func test_the_same_seed_gives_the_same_person() -> void:
	for people: String in AlienLook.ROLES:
		var first: Dictionary = AlienLook.roll(people, "", "same")
		assert_dict(AlienLook.roll(people, "", "same")).is_equal(first)
		var picture: PackedByteArray = PortraitPainter.paint(first).get_data()
		assert_bool(PortraitPainter.paint(first.duplicate()).get_data() == picture).is_true()


func test_unknown_people_and_roles() -> void:
	assert_dict(AlienLook.roll("murmur", "voice", "x")).is_empty()
	assert_str(str(AlienLook.roll("oru", "admiral", "x")["role"])).is_equal("trader")


func test_kindred_records_are_human_ones() -> void:
	for i: int in 30:
		var record: Dictionary = AlienLook.roll("kindred", "elder", "k-%d" % i)
		assert_str(str(record["age"])).is_equal("older")
		assert_bool(record["accessory"] in ["none", "scar"]).is_true()
		record["field"] = "office"
		record["variant"] = "suit"
		assert_array(AppearanceRules.validate(record)).is_empty()


## The Ushen stand tall, the Oru sit low and wide: the outlines alone say who is calling.
func test_the_outlines_tell_the_peoples_apart() -> void:
	for i: int in SEEDS:
		var ushen: Rect2i = _head_box("ushen", "tender", i)
		var oru: Rect2i = _head_box("oru", "trader", i)
		assert_int(ushen.position.y).is_less(oru.position.y - 12)
		assert_int(oru.size.x).is_greater(ushen.size.x + 20)


func test_the_call_window_draws_them() -> void:
	var portrait := PortraitDef.new()
	portrait.id = &"portrait_test_oru"
	portrait.kind = &"alien"
	portrait.params = {"people": "oru", "role": "matriarch", "seed": "x"}
	var made: PortraitRenderer = auto_free(PortraitRenderer.create(portrait))
	var renderer: PixelPortrait = made as PixelPortrait
	assert_object(renderer).is_not_null()
	assert_object(renderer.get_texture()).is_not_null()
	renderer.set_backdrop(ImageTexture.create_from_image(PortraitCanvas.background()))
	assert_float(renderer.get_texture().get_image().get_pixel(1, 1).a).is_equal(0.0)


## The box round everything drawn above row 60.
func _head_box(people: String, role: String, i: int) -> Rect2i:
	var record: Dictionary = AlienLook.roll(people, role, "box-%d" % i)
	return PortraitPainter.paint_figure(record).get_region(Rect2i(0, 0, 96, 60)).get_used_rect()
