class_name CandidateSheet
extends Control
## The top candidate's file on the desk's blotter: their face, name, role and skill on manila. A
## picture laid on the 3D desk.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Size it is laid out at.
const SIZE: Vector2 = Vector2(300, 401)
## Side of the photograph.
const PHOTO: float = 150.0
const _LEFT: float = 26.0

var _candidate: CandidateState = null
var _portrait := StaffPortrait.new()


func _init() -> void:
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.custom_minimum_size = Vector2(PHOTO, PHOTO)
	_portrait.position = Vector2(_LEFT + 6.0, 44)
	add_child(_portrait)


## Shows [param candidate], or a bare file for null.
func show_candidate(candidate: CandidateState) -> void:
	if candidate != null and (_candidate == null or _candidate.id != candidate.id):
		_portrait.show_record(candidate.id, candidate.appearance)
	_candidate = candidate
	_portrait.visible = candidate != null
	_portrait.size = Vector2(PHOTO, PHOTO)
	queue_redraw()


func _draw() -> void:
	DeskPaint.sheet(self, Rect2(Vector2.ZERO, size), DeskPaint.MANILA)
	if _candidate == null:
		return
	draw_rect(Rect2(_portrait.position, Vector2(PHOTO, PHOTO)).grow(7.0), Color8(244, 242, 234))
	draw_rect(Rect2(size.x - 14, 0, 14, size.y), CandidateLook.color_of(_candidate.role))
	var room: float = size.x - _LEFT * 2.0
	var style: RefText = RefText.make(RefText.LABEL, 30, DeskPaint.INK)
	var y: float = 240.0
	for line: String in RefFit.wrapped(style, _candidate.name, room, 2):
		style.draw(self, Vector2(_LEFT, y), line, "lm")
		y += 32.0
	RefText.make(RefText.LABEL, 25, CandidateLook.ink_of(_candidate.role)).draw(
		self, Vector2(_LEFT, y), PersonnelText.role_name(_candidate.role), "lm"
	)
	SkillMarks.draw(self, Vector2(_LEFT, y + 34.0), _candidate.skill, 11.0, DeskPaint.INK)
