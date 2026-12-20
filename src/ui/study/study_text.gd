class_name StudyText
extends RefCounted
## The words of the six study subjects (docs/content/m18-simple-record.md section 4): each hover
## line ("Hydrology: on file. Studied by a Medic."). Pure; translated with the TranslationServer
## so it stays static.
## Bible: docs/content/m18-simple-record.md section 4


## The hover of [param subject], on file or not.
static func hover(subject: StudySubjects.Subject, on_file: bool) -> String:
	var state_key: StringName = &"STUDY_ON_FILE" if on_file else &"STUDY_NOT_ON_FILE"
	return (
		_tr(&"STUDY_HOVER")
		. format(
			{
				"subject": _tr(StudySubjects.caption_key(subject)).capitalize(),
				"state": _tr(state_key),
				"who": who(subject),
			}
		)
	)


## Who studies [param subject]: "a Survey (soldier leader)" for Threats, else the professions.
static func who(subject: StudySubjects.Subject) -> String:
	if subject == StudySubjects.Subject.THREATS:
		return _tr(&"STUDY_BY_SURVEY")
	var names: PackedStringArray = []
	for role: StringName in StudySubjects.roles_for(subject):
		names.append(PersonnelText.role_name(role))
	return ", ".join(names)


static func _tr(key: StringName) -> String:
	return String(TranslationServer.translate(key))
