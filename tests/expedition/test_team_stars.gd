## Tests for TeamStars (M10-05): one row per profession, stars = the best member's check skill
## plus half a star per backup (cap 5), serious injuries counting as rank 1 and not backing up,
## the leader's row lit, the trip's weak spots and the professions no field event rolls.
## Bible: docs/content/m10-many-teams.md section 4
extends GdUnitTestSuite

const Fixture := preload("res://tests/expedition/expedition_fixture.gd")


func _person(game: GameState, role: StringName, skill: int) -> PersonState:
	var person := PersonState.new()
	person.id = StringName("star_%s_%d_%d" % [role, skill, game.staff.people.size()])
	person.name = "Star %d" % game.staff.people.size()
	person.role = role
	person.skill = skill
	game.staff.people.append(person)
	return person


func _row(rows: Array[TeamStars.Row], role: StringName) -> TeamStars.Row:
	for row: TeamStars.Row in rows:
		if row.role == role:
			return row
	return null


func test_five_rows_in_profession_order() -> void:
	var rows: Array[TeamStars.Row] = TeamStars.rows(Fixture.state(), [], 0)
	assert_int(rows.size()).is_equal(5)
	for index: int in rows.size():
		assert_str(String(rows[index].role)).is_equal(String(TeamStars.ROLES[index]))
		assert_float(rows[index].stars).is_equal(0.0)
		assert_bool(rows[index].is_weak()).is_false()


func test_best_rank_plus_half_a_star_per_backup() -> void:
	var game: GameState = Fixture.state()
	var leader: PersonState = _person(game, StartingStaff.SOLDIER, 3)
	var second: PersonState = _person(game, StartingStaff.SOLDIER, 4)
	var third: PersonState = _person(game, StartingStaff.SOLDIER, 1)
	var engineer: PersonState = _person(game, StartingStaff.ENGINEER, 2)
	var people: Array[StringName] = [leader.id, second.id, third.id, engineer.id]
	var purpose: int = ExpeditionState.Purpose.MILITARY
	var rows: Array[TeamStars.Row] = TeamStars.rows(game, people, purpose)
	var military: TeamStars.Row = _row(rows, StartingStaff.SOLDIER)
	assert_str(String(military.roller_id)).is_equal(String(second.id))
	assert_int(military.skill).is_equal(4)
	assert_int(military.backups).is_equal(2)
	assert_float(military.stars).is_equal(5.0)
	assert_bool(military.is_purpose).is_true()
	var salvage: TeamStars.Row = _row(rows, StartingStaff.ENGINEER)
	assert_float(salvage.stars).is_equal(2.0)
	assert_bool(salvage.is_purpose).is_false()
	InjuryRules.injure(second, PersonState.Injury.SERIOUS)
	military = _row(TeamStars.rows(game, people, purpose), StartingStaff.SOLDIER)
	assert_str(String(military.roller_id)).is_equal(String(leader.id))
	assert_float(military.stars).is_equal(3.5)


func test_stars_of_caps_at_five() -> void:
	assert_float(TeamStars.stars_of(2, 1)).is_equal(2.5)
	assert_float(TeamStars.stars_of(5, 2)).is_equal(5.0)
	assert_float(TeamStars.stars_of(1, -1)).is_equal(1.0)


func test_weak_rows_are_checked_professions_nobody_has() -> void:
	var game: GameState = Fixture.state()
	var soldier: PersonState = _person(game, StartingStaff.SOLDIER, 2)
	var purpose: int = ExpeditionState.Purpose.MILITARY
	var rows: Array[TeamStars.Row] = TeamStars.rows(game, [soldier.id], purpose)
	var checked: Array[StringName] = TeamStars.checked_roles(purpose)
	for row: TeamStars.Row in rows:
		var expect_weak: bool = row.role in checked and row.role != StartingStaff.SOLDIER
		assert_bool(row.is_weak()).override_failure_message(String(row.role)).is_equal(expect_weak)


## Medics lead the Biological checks (M12-01); analysts lead Inhabitants, which has no event yet.
func test_analysts_have_no_field_checks_yet() -> void:
	var rolled: Array[StringName] = TeamStars.rolled_roles()
	assert_bool(StartingStaff.ANALYST in rolled).is_false()
	assert_bool(StartingStaff.MEDIC in rolled).is_true()
	var rows: Array[TeamStars.Row] = TeamStars.rows(Fixture.state(), [], 0)
	assert_bool(_row(rows, StartingStaff.SOLDIER).has_checks).is_true()
	assert_bool(_row(rows, StartingStaff.ANALYST).has_checks).is_false()
