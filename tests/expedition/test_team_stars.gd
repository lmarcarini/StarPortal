## Tests for TeamStars (M12-03; stars from M10-05): one row per visible threat category, rolled
## by its lead profession (the Engineer leads two), then the Medic's passive row; Inhabitants once
## people are found; stars = the best member's check skill, whole (cap 5; backups only counted),
## serious injuries counting as rank 1; the leader's rows lit; each row against the threat known
## on the destination, with a red lamp where the stars are below the known level plus one.
## Bible: docs/content/location-record.md section 3; m10-many-teams.md section 4
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")
const C := ThreatRules.Category


func _person(game: GameState, role: StringName, skill: int) -> PersonState:
	var person := PersonState.new()
	person.id = StringName("star_%s_%d_%d" % [role, skill, game.staff.people.size()])
	person.name = "Star %d" % game.staff.people.size()
	person.role = role
	person.skill = skill
	game.staff.people.append(person)
	return person


func _row(rows: Array[TeamStars.Row], category: int) -> TeamStars.Row:
	for row: TeamStars.Row in rows:
		if row.category == category:
			return row
	return null


func test_category_rows_then_the_medics() -> void:
	var game: GameState = Fixture.state()
	var rows: Array[TeamStars.Row] = TeamStars.rows(game, [])
	assert_int(rows.size()).is_equal(6)
	var expected: Array[StringName] = [
		StartingStaff.ENGINEER,
		StartingStaff.MEDIC,
		StartingStaff.SOLDIER,
		StartingStaff.ENGINEER,
		StartingStaff.SCIENTIST,
		StartingStaff.MEDIC,
	]
	for index: int in rows.size():
		assert_str(String(rows[index].role)).is_equal(String(expected[index]))
		assert_float(rows[index].stars).is_equal(0.0)
		assert_bool(rows[index].is_weak()).is_false()
	assert_bool(rows[5].is_passive()).is_true()
	assert_str(rows[5].check_key).is_equal(TeamStars.MEDICAL_KEY)
	game.worlds.statuses[&"world_people"] = WorldsState.WorldStatus.CONTACTED
	rows = TeamStars.rows(game, [])
	assert_int(rows.size()).is_equal(7)
	assert_str(String(_row(rows, C.INHABITANTS).role)).is_equal(String(StartingStaff.ANALYST))


func test_best_rank_with_backups_counted() -> void:
	var game: GameState = Fixture.state()
	var leader: PersonState = _person(game, StartingStaff.SOLDIER, 3)
	var second: PersonState = _person(game, StartingStaff.SOLDIER, 4)
	var third: PersonState = _person(game, StartingStaff.SOLDIER, 1)
	var engineer: PersonState = _person(game, StartingStaff.ENGINEER, 2)
	var people: Array[StringName] = [leader.id, second.id, third.id, engineer.id]
	var rows: Array[TeamStars.Row] = TeamStars.rows(game, people)
	var hostile: TeamStars.Row = _row(rows, C.HOSTILE)
	assert_str(String(hostile.roller_id)).is_equal(String(second.id))
	assert_int(hostile.skill).is_equal(4)
	assert_int(hostile.backups).is_equal(2)
	assert_float(hostile.stars).is_equal(4.0)
	assert_bool(hostile.is_purpose).is_true()
	for category: int in [C.ENVIRONMENTAL, C.TECHNOLOGICAL]:
		assert_float(_row(rows, category).stars).is_equal(2.0)
		assert_bool(_row(rows, category).is_purpose).is_false()
	InjuryRules.injure(second, PersonState.Injury.SERIOUS)
	hostile = _row(TeamStars.rows(game, people), C.HOSTILE)
	assert_str(String(hostile.roller_id)).is_equal(String(leader.id))
	assert_float(hostile.stars).is_equal(3.0)


func test_an_engineer_leader_lights_both_of_their_rows() -> void:
	var game: GameState = Fixture.state()
	var engineer: PersonState = _person(game, StartingStaff.ENGINEER, 3)
	var rows: Array[TeamStars.Row] = TeamStars.rows(game, [engineer.id])
	assert_bool(_row(rows, C.ENVIRONMENTAL).is_purpose).is_true()
	assert_bool(_row(rows, C.TECHNOLOGICAL).is_purpose).is_true()
	assert_bool(_row(rows, C.HOSTILE).is_purpose).is_false()


## Whole stars only (noise audit, 2026-12-12): backups add no half star.
func test_stars_of_is_whole_and_caps_at_five() -> void:
	assert_float(TeamStars.stars_of(2)).is_equal(2.0)
	assert_float(TeamStars.stars_of(7)).is_equal(5.0)
	assert_float(TeamStars.stars_of(-1)).is_equal(0.0)


## Unknown threats light no lamp; a measured one does where it is above the stars.
func test_lamp_where_the_known_threat_is_above_the_stars() -> void:
	var game: GameState = Fixture.state()
	var world: StringName = Fixture.WORLD_ID
	var facts: WorldFacts = WorldFactRules.facts_for_id(game.galaxy, world)
	var soldier: PersonState = _person(game, StartingStaff.SOLDIER, 1)
	var rows: Array[TeamStars.Row] = TeamStars.rows(game, [soldier.id], world)
	for row: TeamStars.Row in rows:
		assert_bool(row.has_lamp()).is_false()
	for category: C in ThreatRules.visible_categories(false):
		WorldProgress.raise_fact(
			game,
			WorldProgress.FactChange.create(
				world, WorldProgress.category_fact(category), WorldReport.Confidence.FAIR, &"t"
			)
		)
	rows = TeamStars.rows(game, [soldier.id], world)
	for row: TeamStars.Row in rows:
		if row.is_passive():
			assert_bool(row.has_lamp()).is_false()
			continue
		var level: int = ThreatRules.level_of(facts, row.category as ThreatRules.Category)
		assert_int(row.known.high).is_equal(level)
		assert_bool(row.has_lamp()).override_failure_message(row.check_key).is_equal(
			level > 0 and row.stars < level + TeamStars.LAMP_MARGIN
		)


## An estimate lights the lamp by the top of its range; the stars must beat the level by one;
## a None threat never lights it.
func test_an_estimate_counts_at_its_top() -> void:
	var row := TeamStars.Row.new()
	row.category = C.HOSTILE
	row.stars = 2.0
	row.known.confidence = WorldReport.Confidence.POOR
	row.known.low = ThreatRules.Level.LOW
	row.known.high = ThreatRules.Level.HIGH
	assert_bool(row.has_lamp()).is_true()
	row.known.high = ThreatRules.Level.MODERATE
	assert_bool(row.has_lamp()).is_true()
	row.stars = 3.0
	assert_bool(row.has_lamp()).is_false()
	row.stars = 0.0
	row.known.high = ThreatRules.Level.NONE
	assert_bool(row.has_lamp()).is_false()
	row.known.high = -1
	assert_bool(row.has_lamp()).is_false()
