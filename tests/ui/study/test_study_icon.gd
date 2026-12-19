## Tests for StudyIcon (M18-04): lit in the subject's colour, grey when not, the NEW flag and the
## hover; every subject draws without errors.
## Bible: docs/content/m18-simple-record.md section 4
extends GdUnitTestSuite


func test_states_and_drawing() -> void:
	for subject: StudySubjects.Subject in StudySubjects.all():
		var icon: StudyIcon = auto_free(StudyIcon.new())
		add_child(icon)
		icon.show_subject(subject, true, true, "hover")
		icon.size = icon.get_combined_minimum_size()
		assert_object(icon.ink()).is_equal(StudySubjects.COLORS[subject])
		assert_bool(icon.is_new).is_true()
		assert_str(icon.tooltip_text).is_equal("hover")
		icon.show_subject(subject, false)
		assert_object(icon.ink()).is_equal(StudySubjects.GREY)
		assert_bool(icon.is_new).is_false()
		await get_tree().process_frame
	var lone: StudyIcon = auto_free(StudyIcon.new())
	assert_float(lone.get_combined_minimum_size().y).is_greater(30.0)
