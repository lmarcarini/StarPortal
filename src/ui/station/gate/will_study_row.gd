class_name WillStudyRow
extends Control
## The mission sheet's Will study (M18-06, docs/content/m18-simple-record.md section 6): a WILL
## STUDY heading over the six study icons, each in its colour when someone on the team studies it
## (StudySubjects.studied_by: Threats only on a Survey) and grey when nobody does, with a green NEW
## tag on a studied subject the destination's record does not have on file yet. Drawn on paper;
## changes nothing.
## Bible: docs/content/m18-simple-record.md sections 4 and 6

## Width of the row, height of its heading and the icon pitch.
const WIDTH: float = 304.0
const HEAD_HEIGHT: float = 20.0
const PITCH: float = 50.0
const ICON_PX: float = 26.0

var _icons: Array[StudyIcon] = []
var _studied: Array[StudySubjects.Subject] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for subject: StudySubjects.Subject in StudySubjects.all():
		var icon := StudyIcon.new()
		icon.name = "Study_%d" % subject
		icon.has_caption = false
		icon.icon_px = ICON_PX
		icon.position = Vector2(subject * PITCH + 4.0, HEAD_HEIGHT + 10.0)
		icon.size = Vector2(ICON_PX, ICON_PX)
		add_child(icon)
		_icons.append(icon)
	custom_minimum_size = Vector2(WIDTH, HEAD_HEIGHT + ICON_PX + 14.0)
	size = custom_minimum_size


## Shows what the team of [param people] (leader first) on a trip of [param purpose] studies on
## [param world_id] in [param state].
func show_team(
	state: GameState, people: Array[StringName], purpose: int, world_id: StringName
) -> void:
	var roles: Array[StringName] = []
	for person_id: StringName in people:
		var person: PersonState = state.staff.find_person(person_id)
		if person != null:
			roles.append(person.role)
	_studied = StudySubjects.studied_by(roles, purpose)
	var report: WorldReport = state.worlds.report_of(world_id)
	for subject: StudySubjects.Subject in StudySubjects.all():
		var studied: bool = _studied.has(subject)
		var known: bool = StudySubjects.on_file(report, subject)
		var fresh: bool = studied and not known
		_icons[subject].show_subject(subject, studied, fresh, StudyText.hover(subject, known))
	queue_redraw()


## The subjects the team studies, in display order.
func get_studied() -> Array[StudySubjects.Subject]:
	return _studied.duplicate()


## The icons, in StudySubjects order.
func get_icons() -> Array[StudyIcon]:
	return _icons


func _draw() -> void:
	var head: RefText = RefText.make(RefText.LABEL, 14, Color8(90, 84, 66), 2.0)
	head.draw(self, Vector2.ZERO, tr(&"STATION_WILL_STUDY"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()
