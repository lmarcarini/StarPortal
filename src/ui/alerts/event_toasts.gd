class_name EventToasts
extends Node
## Shows a short toast for a notice the simulation posts (EventBus.notice_posted) that nothing
## else on screen tells, such as a document arriving. The game never pauses for it. Notices the
## wire already carries get no toast: one event is told once (owner, 2026-12-23).
## Bible: game-design.md#time-real-time-with-pause

## Seconds a notice stays on screen.
const SECONDS: float = 4.0
## Notices the wire tells.
const ON_WIRE: Array[StringName] = [&"research_done", &"capacitors_installed", &"incoming_wormhole"]

var _show: Callable


## Shows each notice through [param show], called as show(line, seconds).
func _init(show: Callable) -> void:
	name = &"EventToasts"
	_show = show


func _enter_tree() -> void:
	EventBus.notice_posted.connect(_on_notice_posted)


func _exit_tree() -> void:
	EventBus.notice_posted.disconnect(_on_notice_posted)


## The translation key of the toast for notice [param reason]: NOTICE_<REASON>.
static func key_of(reason: StringName) -> StringName:
	return StringName("NOTICE_%s" % String(reason).to_upper())


func _on_notice_posted(reason: StringName) -> void:
	if ON_WIRE.has(reason):
		return
	_show.call(tr(key_of(reason)), SECONDS)
