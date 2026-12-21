## Tests for the Expeditions unlock (ExpeditionUnlock, StaffCareSystem): it comes with the first
## Probed world (or a direct call), sets its flag once, lets the Infirmary be built (never
## research) and adds nobody to the roster; lent soldiers of older saves become ordinary ones;
## medics join the candidate draw.
## Bible: docs/content/m3-beyond-the-ring.md sections 4 and 9
extends GdUnitTestSuite

const DAY: int = TimeMath.TICKS_PER_DAY

var _defs: GameDefs
var _game: GameState
var _system: StaffCareSystem


func before_test() -> void:
	_defs = GameDefs.from_registry(Registry)
	_game = ConstructionFixture.state()
	_game.balance = _defs.balance
	_system = StaffCareSystem.new()


func test_locked_before_the_unlock_and_not_research() -> void:
	assert_bool(ExpeditionUnlock.is_unlocked(_game)).is_false()
	var result: CommandResult = UnlockRules.can_build_room(_game, ExpeditionUnlock.INFIRMARY_DEF)
	assert_str(String(result.error_code)).is_equal("needs_staff")
	var project: StringName = UnlockRules.project_for(
		UnlockFixture.research(), UnlockRules.EFFECT_UNLOCK_ROOM, ExpeditionUnlock.INFIRMARY_DEF
	)
	assert_str(String(project)).is_empty()
	for def: ResearchDef in _defs.research:
		assert_str(String(def.id)).not_contains("infirmary")


func test_first_locked_world_unlocks() -> void:
	_system.tick(_game)
	assert_bool(ExpeditionUnlock.is_unlocked(_game)).is_false()
	_game.worlds.statuses[&"world_x"] = WorldsState.WorldStatus.LOCKED
	_system.tick(_game)
	assert_bool(ExpeditionUnlock.is_unlocked(_game)).is_true()
	assert_bool(_game.flags[ExpeditionUnlock.FLAG]).is_true()
	assert_bool(UnlockRules.can_build_room(_game, ExpeditionUnlock.INFIRMARY_DEF).is_ok).is_true()


## Nobody joins the base with the unlock: every soldier is hired (owner decision 2026-12-21).
func test_unlock_happens_once_and_adds_nobody() -> void:
	var headcount: int = StaffRules.headcount(_game)
	_game.events.drain()
	assert_bool(ExpeditionUnlock.unlock(_game)).is_true()
	assert_bool(ExpeditionUnlock.unlock(_game)).is_false()
	assert_int(StaffRules.headcount(_game)).is_equal(headcount)
	assert_array(_game.events.drain()).is_empty()


## A v40 save's lent soldier stays as an ordinary one, using a bed, and the Log line that lent
## them reads as an arrival; the input is not changed.
func test_v40_save_keeps_a_lent_soldier_as_an_ordinary_one() -> void:
	var state: Dictionary = JSON.parse_string(JSON.stringify(_game.to_dict()))
	var staff: Dictionary = state["staff"]
	staff["lent_due"] = [5000]
	var people: Array = staff["people"]
	for person: Dictionary in people:
		person["lent"] = person == people[-1]
	var args: Dictionary = {
		"name": "Sgt Owen Hale", "reason": "lent", "role": "role_soldier", "skill": 3
	}
	state["operations_log"]["entries"] = [
		{"kind": "staff", "tick": 0, "world_id": "", "args": args}
	]
	var save: Dictionary = {"format_version": 40, "tick": 0, "state": state}
	var before: Dictionary = save.duplicate(true)
	var result: Result = SaveMigrator.migrate(save)
	assert_bool(result.is_ok).is_true()
	assert_dict(save).is_equal(before)
	var migrated: Dictionary = result.value["state"]
	assert_array(GameState.validate_dict(migrated, _defs)).is_empty()
	var migrated_staff: Dictionary = migrated["staff"]
	assert_bool(migrated_staff.has("lent_due")).is_false()
	for person: Dictionary in migrated_staff["people"]:
		assert_bool(person.has("lent")).is_false()
	var loaded: GameState = GameState.from_dict(migrated)
	assert_int(StaffRules.beds_used(loaded)).is_equal(people.size())
	var line: String = LogLineText.staff_line(loaded.operations_log.entries[0].args)
	assert_str(line).contains("Sgt Owen Hale").contains("arrived")


## Soldiers are drawn from the start (owner playtest 2026-12-10); medics only after the unlock.
func test_soldiers_from_the_start_and_medics_only_after_the_unlock() -> void:
	var recruitment := RecruitmentSystem.new(_defs.balance, _defs.roles, _defs.staff_names)
	var before: Dictionary[StringName, int] = _draw_roles(recruitment, 1, 300)
	assert_int(before.get(StartingStaff.SOLDIER, 0)).is_greater(0)
	assert_int(before.get(StartingStaff.MEDIC, 0)).is_zero()
	ExpeditionUnlock.unlock(_game)
	var after: Dictionary[StringName, int] = _draw_roles(recruitment, 301, 1500)
	var total: int = 0
	for role: StringName in after:
		total += after[role]
	var medics: int = after.get(StartingStaff.MEDIC, 0)
	assert_int(after.get(StartingStaff.SOLDIER, 0)).is_greater(0)
	assert_int(medics).is_greater(0)
	assert_float(float(medics) / total).is_between(0.12, 0.3)


## Runs the settlements of days [param first] to [param last]; counts each arrival's role.
func _draw_roles(system: RecruitmentSystem, first: int, last: int) -> Dictionary[StringName, int]:
	var counts: Dictionary[StringName, int] = {}
	for day: int in range(first, last + 1):
		_game.clock.tick = day * DAY
		var newest: int = _game.recruitment.next_candidate_number
		system.on_day(_game)
		if _game.recruitment.next_candidate_number == newest:
			continue
		var role: StringName = _game.recruitment.candidates[-1].role
		counts[role] = counts.get(role, 0) + 1
	return counts


func test_new_roles_have_pipelines_and_arrival_days() -> void:
	assert_str(String(RecruitmentRules.pipeline_key(StartingStaff.SOLDIER))).is_equal(
		"STAFF_PIPELINE_MILITARY"
	)
	assert_str(String(RecruitmentRules.pipeline_key(StartingStaff.MEDIC))).is_equal(
		"STAFF_PIPELINE_ACADEMIA"
	)
	assert_int(RecruitmentRules.arrival_ticks(_defs.balance, StartingStaff.SOLDIER)).is_equal(
		3 * DAY
	)
	assert_int(RecruitmentRules.arrival_ticks(_defs.balance, StartingStaff.MEDIC)).is_equal(5 * DAY)
