## Tests for the six study subjects (M18-04, StudySubjects and StudyText): their facts, on file
## once any fact is Measured or better, who studies each, and the hover line.
## Bible: docs/content/m18-simple-record.md section 4
extends GdUnitTestSuite

const S := StudySubjects.Subject
const F := WorldReport.Fact
const C := WorldReport.Confidence


func _raise(
	report: WorldReport, fact: WorldReport.Fact, confidence: WorldReport.Confidence
) -> void:
	var entry := WorldReport.Entry.new()
	entry.confidence = confidence
	entry.source = &"team"
	report.entries[fact] = entry


func test_six_subjects_in_order() -> void:
	assert_array(StudySubjects.all()).is_equal(
		[S.THREATS, S.TERRAIN, S.LIFE, S.RESOURCES, S.HYDROLOGY, S.RUINS]
	)
	assert_int(StudySubjects.COLORS.size()).is_equal(6)
	assert_int(StudySubjects.CAPTION_KEYS.size()).is_equal(6)


func test_on_file_once_any_fact_is_measured() -> void:
	var report := WorldReport.new()
	assert_bool(StudySubjects.on_file(report, S.LIFE)).is_false()
	_raise(report, F.ANIMALS, C.POOR)
	assert_bool(StudySubjects.on_file(report, S.LIFE)).is_false()
	_raise(report, F.ANIMALS, C.FAIR)
	assert_bool(StudySubjects.on_file(report, S.LIFE)).is_true()
	assert_bool(StudySubjects.on_file(report, S.THREATS)).is_false()
	_raise(report, F.THREAT, C.GOOD)
	assert_bool(StudySubjects.on_file(report, S.THREATS)).is_true()


func test_who_studies_what() -> void:
	var soldier: StringName = StartingStaff.SOLDIER
	var engineer: StringName = StartingStaff.ENGINEER
	var scientist: StringName = StartingStaff.SCIENTIST
	var medic: StringName = StartingStaff.MEDIC
	var analyst: StringName = StartingStaff.ANALYST
	assert_array(StudySubjects.roles_for(S.THREATS)).is_empty()
	assert_array(StudySubjects.roles_for(S.TERRAIN)).is_equal([soldier, engineer])
	assert_array(StudySubjects.roles_for(S.LIFE)).is_equal([scientist, medic])
	assert_array(StudySubjects.roles_for(S.RESOURCES)).is_equal([engineer, scientist])
	assert_array(StudySubjects.roles_for(S.HYDROLOGY)).is_equal([medic])
	assert_array(StudySubjects.roles_for(S.RUINS)).is_equal([analyst])


func test_studied_by_a_team() -> void:
	var survey: int = ExpeditionState.Purpose.SURVEY
	var roles: Array[StringName] = [
		StartingStaff.SOLDIER, StartingStaff.SCIENTIST, StartingStaff.MEDIC, StartingStaff.ANALYST
	]
	assert_array(StudySubjects.studied_by(roles, survey)).is_equal(
		[S.THREATS, S.TERRAIN, S.LIFE, S.RESOURCES, S.HYDROLOGY, S.RUINS]
	)
	var scientific: int = ExpeditionState.Purpose.SCIENTIFIC
	var two: Array[StringName] = [StartingStaff.SCIENTIST, StartingStaff.ANALYST]
	assert_array(StudySubjects.studied_by(two, scientific)).is_equal([S.LIFE, S.RESOURCES, S.RUINS])


func test_any_team_leaves_study_subjects_alone() -> void:
	for subject: StudySubjects.Subject in StudySubjects.all():
		for fact: WorldReport.Fact in StudySubjects.FACTS[subject]:
			assert_bool(ProfessionReturns.ANY_TEAM.has(fact)).is_false()


func test_hover_line() -> void:
	var locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	assert_str(StudyText.hover(S.HYDROLOGY, true)).is_equal("Hydrology: on file. Studied by Medic.")
	assert_str(StudyText.hover(S.THREATS, false)).is_equal(
		"Threats: not studied yet. Studied by a Survey (soldier leader)."
	)
	TranslationServer.set_locale(locale)
