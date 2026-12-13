## Tests for the team's stars panel (noise audit, 2026-12-12): only the threat categories known
## on the destination are drawn, the rest fold into one Unknown threats line.
## Bible: docs/content/location-record.md section 3; m10-many-teams.md section 4
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")


## Only the categories known on the destination are drawn; the rest fold into one Unknown
## threats line (noise audit, 2026-12-12), which goes once all are known.
func test_stars_show_only_known_threats() -> void:
	var state: GameState = Fixture.state()
	var soldier: PersonState = Fixture.person_of(state, StartingStaff.SOLDIER)
	var panel: TeamStarsPanel = auto_free(TeamStarsPanel.new())
	add_child(panel)
	var people: Array[StringName] = [soldier.id]
	panel.show_team(state, people, Fixture.WORLD_ID)
	var categories: int = panel.get_rows().size() - 1
	var unknown: int = 0
	for row: TeamStars.Row in panel.get_rows():
		if not row.is_passive() and row.known.confidence == WorldReport.Confidence.NONE:
			unknown += 1
			assert_bool(row in panel.get_shown_rows()).is_false()
	assert_int(panel.unknown_count()).is_equal(unknown)
	assert_int(panel.get_shown_rows().size()).is_equal(categories + 1 - unknown)
	for category: ThreatRules.Category in ThreatRules.visible_categories(false):
		var fact: WorldReport.Fact = WorldProgress.category_fact(category)
		WorldProgress.raise_fact(
			state,
			WorldProgress.FactChange.create(
				Fixture.WORLD_ID, fact, WorldReport.Confidence.FAIR, &"t"
			)
		)
	panel.show_team(state, people, Fixture.WORLD_ID)
	assert_int(panel.unknown_count()).is_equal(0)
	assert_int(panel.get_shown_rows().size()).is_equal(categories + 1)
