class_name DialFailureShow
extends Node
## Plays a dial that fails in the portal view (owner, 2026-12-31). The address is dialled on the
## alien panel as any other; then the panel gives way to the Ring, which shows why nothing opened
## (HorizonFailure) while the view's plate says it in words. After it the view closes, and
## [signal finished] says so. Esc, Enter or (A) ends it early.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Composing)

## The show of [param reason] is over and the portal view has closed.
signal finished(reason: HorizonFailure.Kind)

var _portal: PortalView = null
var _ring: RingLayer = null
var _reason: HorizonFailure.Kind = HorizonFailure.Kind.NONE
var _sound: AudioStreamPlayer = null
var _stream: AudioStream = null


## Plays in [param portal].
func install(portal: PortalView) -> void:
	name = "DialFailureShow"
	_portal = portal


## Plays on [param ring] from now on; a show still running ends.
func setup(ring: RingLayer) -> void:
	_end()
	_ring = ring


## Starts the show of [param reason]: the view opens (it holds the clock) and the Ring plays it.
func play(reason: HorizonFailure.Kind) -> void:
	if _ring == null or reason == HorizonFailure.Kind.NONE:
		finished.emit(reason)
		return
	_reason = reason
	_portal.failing = true
	_portal.call_line = HorizonFailure.LINES[reason]
	_ring.fail(reason)
	_portal.open()
	_sound = Audio.play(HorizonFailure.SOUNDS[reason])
	_stream = _sound.stream if _sound != null else null


## True while a show plays.
func is_playing() -> bool:
	return _reason != HorizonFailure.Kind.NONE


## Ends the show at once, its sound too.
func skip() -> void:
	if not is_playing():
		return
	if is_instance_valid(_sound) and _sound.stream == _stream:
		_sound.stop()
	_end()


func _process(_delta: float) -> void:
	if not is_playing():
		return
	if not _portal.visible:
		# The player went to another station.
		skip()
	elif not _ring.failure.is_playing() and not _ring.is_flashing_failure():
		_end()


func _input(event: InputEvent) -> void:
	if not is_playing() or not _portal.is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"ui_accept"):
		skip()
		get_viewport().set_input_as_handled()


func _end() -> void:
	if not is_playing():
		return
	var reason: HorizonFailure.Kind = _reason
	_reason = HorizonFailure.Kind.NONE
	_ring.end_failure()
	_portal.failing = false
	_portal.call_line = ""
	_portal.leave()
	finished.emit(reason)
