class_name StampKey
extends Button
## A hand stamp on the dossier's tray (owner, 2026-12-16; redrawn 2026-12-25; after Papers,
## Please): a lacquered handle over a wooden mount whose label shows the word in its ink, HIRE in
## green or REJECT in red (StampPaint). It lifts under the pointer and goes down on its ink pad
## when pressed. A refused stamp is greyed and its hover says why.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## How far the stamp stands off its pad, at rest and under the pointer, in pixels.
const REST_LIFT: float = 3.0
const HOVER_LIFT: float = 9.0

## The word on the label: a translation key.
var word: StringName = &""
## The ink colour.
var ink: Color = DeskPaint.INK


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(box, StyleBoxEmpty.new())


func _draw() -> void:
	StampPaint.stamp(self, tr(word), ink, _lift(), disabled)
	if has_focus(true):
		RefPaint.outline(self, Rect2(Vector2.ZERO, size).grow(2.0), RefPaint.AMBER_HI, 2.0)


## How far the stamp is raised: picked up under the pointer, down on its pad when pressed.
func _lift() -> float:
	if disabled or is_pressed():
		return 0.0
	return HOVER_LIFT if is_hovered() else REST_LIFT
