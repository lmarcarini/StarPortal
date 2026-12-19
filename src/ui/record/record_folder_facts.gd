class_name RecordFolderFacts
extends VBoxContainer
## The objective block of a location's folder (docs/content/m18-simple-record.md section 3): Biome,
## Temperature and Atmosphere as ruled rows (a tracked caption left, the value right in the
## typewriter face; "—" until the Drone has flown), THREAT LEVEL over the threat stamp (the one
## level a Survey learnt), and ON FILE over the six study subjects, lit once on file. Reads state
## only.
## Bible: docs/content/m18-simple-record.md section 3

const _F := WorldReport.Fact
const _KEYS: PackedStringArray = [
	"RECORD_FACT_BIOME", "RECORD_FACT_TEMPERATURE", "RECORD_FACT_ATMOSPHERE"
]

var _values: Dictionary[String, Label] = {}
var _stamp: ThreatStamp = ThreatStamp.new()
var _icons: Array[StudyIcon] = []


func _init() -> void:
	add_theme_constant_override(&"separation", 6)
	for key: String in _KEYS:
		var row := HBoxContainer.new()
		var name_label: Label = RecordFolderLook.caption(key)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(name_label)
		var value: Label = RecordFolderLook.label(RefText.MONO_BOLD, 22, DeskPaint.INK)
		value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		add_child(row)
		add_child(RecordFolderLook.rule())
		_values[key] = value
	_add_spacer(10)
	add_child(RecordFolderLook.caption(&"RECORD_THREAT_LEVEL"))
	add_child(_stamp)
	_add_spacer(6)
	add_child(RecordFolderLook.caption(&"RECORD_ON_FILE"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	for subject: StudySubjects.Subject in StudySubjects.all():
		var icon := StudyIcon.new()
		icon.name = "Study%d" % subject
		row.add_child(icon)
		_icons.append(icon)
	add_child(row)


## Shows the block of [param world_id] from [param state].
func show_world(state: GameState, world_id: StringName) -> void:
	_values["RECORD_FACT_BIOME"].text = RecordFolderText.biome(state, world_id)
	_values["RECORD_FACT_TEMPERATURE"].text = RecordFolderText.value(
		state, world_id, _F.TEMPERATURE
	)
	var air: String = RecordFolderText.value(state, world_id, _F.ATMOSPHERE)
	_values["RECORD_FACT_ATMOSPHERE"].text = air.left(1).to_upper() + air.substr(1)
	var level: int = RecordFolderText.threat_level(state, world_id)
	_stamp.show_level(level, RecordFolderText.threat_text(level))
	var report: WorldReport = state.worlds.report_of(world_id)
	for subject: StudySubjects.Subject in StudySubjects.all():
		var known: bool = StudySubjects.on_file(report, subject)
		_icons[subject].show_subject(subject, known, false, StudyText.hover(subject, known))


## Returns the value shown beside [param label] ("Biome", "Temperature", "Atmosphere"), or "".
func get_value_of(label: String) -> String:
	for key: String in _values:
		if tr(key) == label:
			return _values[key].text
	return ""


## Returns the threat stamp.
func get_stamp() -> ThreatStamp:
	return _stamp


## Returns the six study icons, in StudySubjects order.
func get_study_icons() -> Array[StudyIcon]:
	return _icons


func _add_spacer(height: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, height)
	add_child(gap)
