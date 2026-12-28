class_name StudyIcon
extends Control
## One study subject as a control (docs/content/m18-simple-record.md section 4): its line icon in
## the subject's colour when lit, grey when not, an optional caption under it and an optional green
## NEW tag at its top right; the hover is the subject's StudyText line. Draws only.
## Bible: docs/content/m18-simple-record.md sections 4 and 6

## Height of the caption line, in pixels.
const CAPTION_HEIGHT: float = 20.0

## The subject drawn.
var subject: StudySubjects.Subject = StudySubjects.Subject.THREATS
## Icon size in pixels.
var icon_px: float = 30.0
## True when drawn in the subject's colour (on file, or studied by the team).
var is_lit: bool = false
## True when the caption is drawn under the icon.
var has_caption: bool = true
## True when the NEW tag is drawn.
var is_new: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


## Shows [param shown] lit or not, with or without the NEW tag, and [param hover] as its tooltip.
func show_subject(
	shown: StudySubjects.Subject, lit: bool, fresh: bool = false, hover: String = ""
) -> void:
	subject = shown
	is_lit = lit
	is_new = fresh
	tooltip_text = hover
	update_minimum_size()
	queue_redraw()


## The ink the icon is drawn in.
func ink() -> Color:
	return StudySubjects.COLORS[subject] if is_lit else StudySubjects.GREY


func _get_minimum_size() -> Vector2:
	var height: float = icon_px + (CAPTION_HEIGHT + 6.0 if has_caption else 0.0)
	return Vector2(maxf(icon_px, 66.0 if has_caption else icon_px), height)


func _draw() -> void:
	var centre: Vector2 = Vector2(size.x * 0.5, icon_px * 0.5)
	StudyPaint.draw(self, subject, centre, icon_px, ink())
	if has_caption:
		var caption: String = TranslationServer.translate(StudySubjects.caption_key(subject))
		var ink_text: Color = DeskPaint.INK if is_lit else StudySubjects.GREY
		var style: RefText = RefText.make(RefText.LABEL_MEDIUM, 13, ink_text, 1.0)
		RefFit.shrunk(style, caption, size.x - 2.0, 10).draw(
			self, Vector2(size.x * 0.5, icon_px + 6.0 + CAPTION_HEIGHT * 0.5), caption, "mm"
		)
	if is_new:
		var tag: String = TranslationServer.translate(&"STUDY_NEW")
		StudyPaint.draw_new_tag(self, centre + Vector2(icon_px * 0.55, -icon_px * 0.62), tag, 12)
