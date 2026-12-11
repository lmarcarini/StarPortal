class_name EventToasts
extends Node
## Shows a short toast for each notice the simulation posts (EventBus.notice_posted): a
## finished research project, a Capacitor Bank coming online, a document arriving. The game
## never pauses for these; the toast, the alert tone, the Wire and the Log tell the player.
## Bible: game-design.md#time-real-time-with-pause

## Seconds a notice stays on screen.
const SECONDS: float = 4.0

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
	_show.call(tr(key_of(reason)), SECONDS)
