## Tests for TeamStars (M12-03; stars from M10-05): one row per visible threat category, rolled
## by its lead profession (the Engineer leads two), then the Medic's passive row; Inhabitants once
## people are found; stars = the best member's check skill, whole (cap 5; backups only counted),
## serious injuries counting as rank 1; the leader's rows lit. No known-threat column or lamps
## since M18-06.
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
