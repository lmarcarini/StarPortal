## Tests for what the 3D portraits wear on the chest: every uniform named exists, every strip named
## is on the sheet, and a uniform's picture shows them.
## Bible: docs/content/portraits.md
extends GdUnitTestSuite


func test_every_uniform_and_strip_exists() -> void:
	for uniform: String in PersonDetails.WORN:
		var parts: PackedStringArray = uniform.split(" ")
		assert_array(AppearanceRules.VARIANTS[parts[0]]).contains([parts[1]])
		for strip: String in PersonDetails.WORN[uniform]:
			assert_array(PersonDetails.STRIPS).contains([strip])


func test_the_sheet_holds_every_strip() -> void:
	var sheet: Image = PersonDetails.SHEET.get_image()
	var high: int = sheet.get_height() / PersonDetails.STRIPS.size()
	assert_int(high * PersonDetails.STRIPS.size()).is_equal(sheet.get_height())
	assert_int(high * 96).is_equal(sheet.get_width() * PersonDetails.ROWS)
	for index: int in PersonDetails.STRIPS.size():
		var strip: Image = sheet.get_region(Rect2i(0, index * high, sheet.get_width(), high))
		assert_bool(strip.is_invisible()).is_false()


func test_a_uniform_has_its_picture() -> void:
	var nurse: Dictionary = {"field": "medicine", "variant": "scrubs"}
	assert_object(PersonDetails.picture_of(nurse)).is_not_null()
	assert_object(PersonDetails.picture_of({"field": "office", "variant": "suit"})).is_null()
