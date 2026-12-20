## Tests for the mission sheet's Hazards (M18-06): every visible threat category and the Medic's
## row are drawn with the team's stars, with no known-threat column and no lamps; a category
## nobody on the team can roll is a weak line naming the profession.
## Bible: docs/content/m18-simple-record.md section 6; m10-many-teams.md section 4
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")


func test_every_category_is_drawn_with_the_stars() -> void:
	var state: GameState = Fixture.state()
	var soldier: PersonState = Fixture.person_of(state, StartingStaff.SOLDIER)
	var panel: TeamStarsPanel = auto_free(TeamStarsPanel.new())
	add_child(panel)
	var people: Array[StringName] = [soldier.id]
	panel.show_team(state, people)
	var categories: int = ThreatRules.visible_categories(false).size()
	assert_int(panel.get_rows().size()).is_equal(categories + 1)
	var hostile_stars: float = 0.0
	for row: TeamStars.Row in panel.get_rows():
		if row.category == ThreatRules.Category.HOSTILE:
			hostile_stars = row.stars
	assert_float(hostile_stars).is_greater(0.0)
	assert_int(panel.weak_lines().size()).is_greater(0)
	assert_str("\n".join(panel.weak_lines())).contains("No ")
	assert_float(panel.size.y).is_equal(
		TeamStarsPanel.HEAD_HEIGHT + (categories + 1) * TeamStarsPanel.ROW_HEIGHT
	)
