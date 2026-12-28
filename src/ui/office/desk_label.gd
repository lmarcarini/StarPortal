class_name DeskLabel
extends Control
## The paper label in a brass holder on a thing of the desk (DOCUMENTS, PERSONNEL), or on the log's
## cover; or a typed letter, for the papers in the tray. A picture laid on the 3D desk.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Sizes a holder's label, the log's label and a letter are laid out at.
const HOLDER: Vector2 = Vector2(290, 62)
const COVER: Vector2 = Vector2(290, 116)
const LETTER: Vector2 = Vector2(415, 310)

## The word's translation key; &"" for a letter.
var label_key: StringName = &""


## A label with the word [param key].
static func make(key: StringName) -> DeskLabel:
	var made := DeskLabel.new()
	made.label_key = key
	return made


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _draw() -> void:
	DeskPaint.sheet(self, Rect2(Vector2.ZERO, size))
	if label_key.is_empty():
		_draw_letter()
		return
	var words: String = tr(label_key)
	var style: RefText = RefText.make(RefText.LABEL, 40, DeskPaint.INK, 3.0)
	RefFit.shrunk(style, words, size.x - 32.0, 20).draw(
		self, size * 0.5 + Vector2(0, 2), words, "mm"
	)


func _draw_letter() -> void:
	draw_rect(Rect2(28, 26, 120, 12), Color(DeskPaint.INK, 0.75))
	draw_rect(Rect2(28, 46, 74, 6), DeskPaint.INK_DIM)
	for i: int in 11:
		var wide: float = size.x - 56.0 - fmod(i * 67.0, 90.0)
		draw_rect(Rect2(28, 80 + i * 18, wide, 5), Color(DeskPaint.INK, 0.45))
