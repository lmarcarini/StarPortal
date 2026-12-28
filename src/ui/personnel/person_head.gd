class_name PersonHead
extends MarginContainer
## The top of a person's page in the Personnel folder: their photo at 2:1 in a white mat, and
## beside it the name, the role in its colour, the skill as diamonds, the pay, and where they do
## better (their lean).
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## White mat round the photo, in pixels.
const _MAT: float = 6.0

var portrait := StaffPortrait.new()
var name_label: Label = label(RefText.LABEL, 30)
var role_label: Label = label(RefText.LABEL, 21)
var skill: SkillRow = SkillRow.make(9.0)
var pay_label: Label = label(RefText.MONO, 17)
var lean_label: Label = label(RefText.LABEL_MEDIUM, 17)

var _line := HBoxContainer.new()


func _init() -> void:
	add_theme_constant_override(&"margin_left", roundi(_MAT))
	add_theme_constant_override(&"margin_top", roundi(_MAT))
	add_theme_constant_override(&"margin_bottom", 14)
	_line.add_theme_constant_override(&"separation", 24)
	portrait.set_portrait_scale(2)
	portrait.size_flags_vertical = SIZE_SHRINK_BEGIN
	_line.add_child(portrait)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = SIZE_EXPAND_FILL
	lines.add_theme_constant_override(&"separation", 8)
	skill.size_flags_horizontal = SIZE_SHRINK_BEGIN
	for part: Control in [name_label, role_label, skill, pay_label, lean_label]:
		lines.add_child(part)
	_line.add_child(lines)
	add_child(_line)
	_line.sort_children.connect(queue_redraw)


## Shows a person or a candidate: [param record] is their portrait's.
func show_face(id: StringName, record: Dictionary) -> void:
	portrait.show_record(id, record)
	portrait.visible = not record.is_empty()
	queue_redraw()


## Writes who [param person] is.
func write_person(person: PersonState) -> void:
	show_face(person.id, person.appearance)
	lean_label.text = PersonnelText.lean_hint(person.lean)
	_write(person.name, person.role, person.skill, person.salary_k)


## Writes who [param candidate] is.
func write_candidate(candidate: CandidateState) -> void:
	show_face(candidate.id, candidate.appearance)
	lean_label.text = PersonnelText.lean_hint(candidate.lean)
	_write(candidate.name, candidate.role, candidate.skill, candidate.salary_k)


func _write(who: String, role: StringName, level: int, salary_k: int) -> void:
	name_label.text = who
	role_label.text = PersonnelText.role_name(role)
	role_label.add_theme_color_override(&"font_color", CandidateLook.ink_of(role))
	skill.skill = level
	skill.tooltip_text = PersonnelText.skill(level)
	pay_label.text = PersonnelText.salary(salary_k)


func _draw() -> void:
	if not portrait.visible:
		return
	var mat := Rect2(_line.position + portrait.position, portrait.size).grow(_MAT)
	DeskPaint.shadow(self, mat)
	draw_rect(mat, Color8(244, 242, 234))


## A line of a page in [param face], wrapped at its spaces.
static func label(face: Font, font_size: int) -> Label:
	var made := Label.new()
	made.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.add_theme_font_override(&"font", face)
	made.add_theme_font_size_override(&"font_size", font_size)
	made.add_theme_color_override(&"font_color", DeskPaint.INK)
	return made
