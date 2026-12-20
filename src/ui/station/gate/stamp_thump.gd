class_name StampThump
extends RefCounted
## The mission sheet's purpose stamp thump (M9-05): when the purpose changes (not on opening) the
## stamp grows to 118% and settles back in 0.16 s; with reduced motion it just changes. Split from
## MissionSheet.
## Bible: docs/content/m9-expeditions-first.md section 5

## The stamp's scale now.
var scale: float = 1.0
var _shown: int = -1
var _tween: Tween = null


## Forgets the purpose shown (the sheet opened): the next one does not thump.
func reset() -> void:
	_shown = -1


## Shows [param purpose] on [param node], calling [param redraw] each step of a thump.
func show_purpose(node: Node, purpose: int, redraw: Callable) -> void:
	var changed: bool = _shown >= 0 and purpose != _shown
	_shown = purpose
	if not changed or not node.is_inside_tree():
		return
	if _tween != null:
		_tween.kill()
	if not Settings.get_bool(&"display", &"ambient_movement"):
		scale = 1.0
		return
	scale = 1.18
	_tween = node.create_tween()
	var step: Callable = func(value: float) -> void:
		scale = value
		redraw.call()
	_tween.tween_method(step, 1.18, 1.0, 0.16).set_trans(Tween.TRANS_BACK)
