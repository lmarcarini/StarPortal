class_name RecordFolderFacts
extends VBoxContainer
## The objective block of a location's folder (docs/content/m18-simple-record.md section 3): Biome,
## Temperature and Atmosphere ("—" until the Drone has flown), the threat stamp (the one level a
## Survey learnt) and the six study subjects, lit once on file. Reads state only.
## Bible: docs/content/m18-simple-record.md section 3

const _F := WorldReport.Fact
const _LABEL_WIDTH: float = 120.0
const _KEYS: PackedStringArray = [
	"RECORD_FACT_BIOME", "RECORD_FACT_TEMPERATURE", "RECORD_FACT_ATMOSPHERE"
]

var _grid: GridContainer = GridContainer.new()
var _values: Dictionary[String, Label] = {}
var _stamp: ThreatStamp = ThreatStamp.new()
var _icons: Array[StudyIcon] = []


func _init() -> void:
	add_theme_constant_override(&"separation", 8)
	_grid.columns = 2
	_grid.add_theme_constant_override(&"h_separation", 12)
	add_child(_grid)
	for key: String in _KEYS:
		var name_label := Label.new()
		name_label.text = key
		name_label.custom_minimum_size.x = _LABEL_WIDTH
		name_label.modulate = Color(1, 1, 1, 0.7)
		_grid.add_child(name_label)
		var value := Label.new()
		value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grid.add_child(value)
		_values[key] = value
	add_child(_stamp)
	var caption := Label.new()
	caption.text = &"RECORD_ON_FILE"
	caption.modulate = Color(1, 1, 1, 0.7)
	add_child(caption)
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
	_values["RECORD_FACT_ATMOSPHERE"].text = RecordFolderText.value(state, world_id, _F.ATMOSPHERE)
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
