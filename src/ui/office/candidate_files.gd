class_name CandidateFiles
extends Button
## The candidate files on the Office desk's blotter (owner, 2026-12-16): the candidates'
## manila files fanned on a leather blotter, the top one showing the face, name and role,
## with a tag counting the files. A click opens the dossier on the first file. With no
## candidate the blotter is bare.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Files drawn in the fan at most.
const FANNED: int = 3
## Blotter tint (above 1: the leather texture is dark).
const LEATHER_TINT: Color = Color(1.5, 1.4, 1.4)

var _candidates: Array[CandidateState] = []
var _portrait := StaffPortrait.new()


func _init() -> void:
	name = &"CandidateFiles"
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_portrait)


func _ready() -> void:
	HoverCard.attach(self, "DESK_FILES_HINT")


## Shows the candidates of [param state].
func show_state(state: GameState) -> void:
	_candidates = state.recruitment.candidates.duplicate()
	disabled = _candidates.is_empty()
	text = str(_candidates.size())
	_portrait.visible = not _candidates.is_empty()
	if not _candidates.is_empty():
		var top: CandidateState = _candidates[0]
		_portrait.show_record(top.id, top.appearance)
		_portrait.position = _top_file().position + Vector2(18, 28)
	queue_redraw()


## How many files lie on the blotter.
func get_count() -> int:
	return _candidates.size()


## The id of the top file's candidate, or &"".
func get_top() -> StringName:
	return &"" if _candidates.is_empty() else _candidates[0].id


func _top_file() -> Rect2:
	return Rect2(size.x - 250, 70, 220, 300)


func _draw() -> void:
	var blotter: Rect2 = Rect2(Vector2.ZERO, size)
	DeskPaint.shadow(self, blotter)
	DeskPaint.tiled(self, blotter, DeskPaint.LEATHER, LEATHER_TINT)
	draw_rect(blotter, Color(0, 0, 0, 0.3), false, 3.0)
	var shown: int = mini(_candidates.size(), FANNED)
	for i: int in range(shown - 1, -1, -1):
		var file: Rect2 = _top_file()
		file.position -= Vector2(i * 34.0, i * 18.0)
		CandidateLook.draw_file(self, file, _candidates[i].role, 120.0 - i * 40.0)
	if shown > 0:
		_draw_top(_candidates[0], _top_file())
		_draw_tag()
	if has_focus(true):
		RefPaint.outline(self, blotter.grow(3.0), RefPaint.AMBER_HI, 2.0)


func _draw_top(candidate: CandidateState, file: Rect2) -> void:
	var photo: Rect2 = Rect2(_portrait.position, Vector2(96, 96)).grow(4.0)
	draw_rect(photo, Color8(240, 238, 230), false, 4.0)
	RefText.make(RefText.LABEL, 22, DeskPaint.INK, 1.0).draw(
		self, file.position + Vector2(16, 160), candidate.name.to_upper(), "lm"
	)
	RefText.make(RefText.MONO, 15, DeskPaint.INK_DIM).draw(
		self,
		file.position + Vector2(16, 190),
		"%s · %s" % [PersonnelText.role_name(candidate.role), PersonnelText.stars(candidate.skill)],
		"lm"
	)


func _draw_tag() -> void:
	var tag: Rect2 = Rect2(size.x - 120, size.y - 46, 104, 34)
	DeskPaint.sheet(self, tag)
	RefText.make(RefText.LABEL, 20, DeskPaint.INK, 2.0).draw(
		self,
		tag.get_center() + Vector2(0, 1),
		tr(&"DESK_FILES").format({"n": _candidates.size()}),
		"mm"
	)
