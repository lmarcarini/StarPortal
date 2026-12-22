class_name PalletTrip
extends RefCounted
## One artefact on its hover pallet and the move it still has to make. A move waits until the
## player can see it: one ordered from a screen that covers the place plays once that closes, and
## one ordered with the player elsewhere is over after [constant HOLD_SECONDS].
## Bible: docs/content/m4-core-systems.md section 5 (The hover pallet)

## Whether the player sees the place: a screen over it holds a move, another view lets it expire.
enum Sight { SEEN, COVERED, AWAY }

## Real seconds a move waits while the player is elsewhere.
const HOLD_SECONDS: float = 30.0

## Uid of the artefact.
var uid: int = -1
## The pallet, with the artefact on it.
var pallet: HoverPallet = null
## Where the artefact stands: a place of its owner (a hall spot, a room uid).
var place: int = 0
## True when the pallet leaves for good at the end of its move.
var leaving: bool = false

var _path: PackedVector3Array = PackedVector3Array()
var _pace: float = HoverPallet.SPEED
var _wait: float = 0.0
var _held: float = 0.0


## Orders a move along [param path], to start [param wait] seconds after it can be seen.
func order(path: PackedVector3Array, wait: float = 0.0, pace: float = HoverPallet.SPEED) -> void:
	_path = path
	_wait = wait
	_pace = pace
	_held = 0.0


## Orders the move of an artefact that is not here yet: hidden until it starts.
func order_in(path: PackedVector3Array, wait: float = 0.0, pace: float = HoverPallet.SPEED) -> void:
	order(path, wait, pace)
	pallet.visible = false


## True while a move is ordered or running.
func is_busy() -> bool:
	return is_waiting() or pallet.is_moving()


## True while a move is ordered and has not started.
func is_waiting() -> bool:
	return not _path.is_empty()


## Moves it on by [param delta] seconds for a player with [param sight] of it.
func advance(delta: float, sight: Sight) -> void:
	if pallet.is_moving():
		pallet.advance(delta)
		return
	if not is_waiting() or sight == Sight.COVERED:
		return
	if sight == Sight.AWAY:
		_held += delta
		if _held >= HOLD_SECONDS:
			pallet.put(_path[_path.size() - 1])
			_begin()
		return
	_wait -= delta
	if _wait <= 0.0:
		if pallet.visible:
			_path[0] = pallet.position
		pallet.go(_path, _pace)
		_begin()


func _begin() -> void:
	_path = PackedVector3Array()
	pallet.visible = true
