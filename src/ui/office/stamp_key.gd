class_name StampKey
extends Button
## A rubber stamp on the dossier's stand (owner, 2026-12-16; after Papers, Please): a wooden
## handle over a rubber face with the word in its ink, HIRE in green or REJECT in red. A
## refused stamp is greyed and its hover says why.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## The word on the rubber: a translation key.
var word: StringName = &""
## The ink colour.
var ink: Color = DeskPaint.INK


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())


func _draw() -> void:
	var lift: float = -6.0 if is_hovered() and not disabled else 0.0
	var knob: Vector2 = Vector2(size.x * 0.5, 30 + lift)
	draw_circle(knob + Vector2(3, 5), 26.0, Color(0, 0, 0, 0.25))
	DeskPaint.tiled(
		self, Rect2(knob - Vector2(26, 26), Vector2(52, 52)), DeskPaint.WOOD, Color(2.2, 2.0, 2.0)
	)
	draw_circle(knob, 26.0, Color(0.55, 0.32, 0.16, 0.55))
	var neck: Rect2 = Rect2(size.x * 0.5 - 10, 52 + lift, 20, 40)
	draw_rect(neck, Color8(92, 60, 34))
	var face: Rect2 = Rect2(10, 92 + lift, size.x - 20, size.y - 104)
	draw_rect(face.grow(2.0), Color8(40, 34, 28))
	draw_rect(face, Color8(58, 52, 46))
	var shown: Color = ink if not disabled else Color(ink, 0.35)
	RefText.make(RefText.LABEL, 28, shown, 3.0).draw(
		self, face.get_center() + Vector2(0, 2), tr(word), "mm"
	)
	if has_focus(true):
		RefPaint.outline(self, Rect2(Vector2.ZERO, size).grow(2.0), RefPaint.AMBER_HI, 2.0)
