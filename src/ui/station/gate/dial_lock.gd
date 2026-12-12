class_name DialLock
extends RefCounted
## The alien panel's lock sequence (the dial seen on the device). The face goes dim and the
## lenses empty; one seal at a time, the glyph of the address flares on the face and lights its
## lens on the curved panel with a clunk, while the sphere swirls. After the seventh the panel
## asks the Ring to resolve ([signal seals_set]); [method open] then locks CAIRN's mark, floods
## the room with light and ends ([signal arrived]); [method fail] flickers the lenses out
## instead and gives the face back ([signal failed]).
## Bible: docs/content/interface-rethink.md section 4 (Gate, Composing)

## The seven seals are set: the Ring may resolve now.
signal seals_set
## The wormhole opened: the light has flooded the room.
signal arrived
## The dial fell through: the face is back to composing.
signal failed

## Seconds between two seals locking; of CAIRN's mark settling; of the flood of light.
const STEP_SECONDS: float = 0.5
const MARK_SECONDS: float = 0.45
const FLOOD_SECONDS: float = 0.6
## Seconds the lenses flicker on a dial that falls through.
const FAIL_SECONDS: float = 0.9
## Clunk pitch of the first seal and of the seventh.
const PITCH_LOW: float = 0.9
const PITCH_HIGH: float = 1.3

var _host: Control = null
var _keys: Array[GlyphKey] = []
var _lamps: SealSlots = null
var _sphere: DialSphere = null
var _flood: ColorRect = null
var _address: GateAddress = null
var _tween: Tween = null
var _locked: int = 0
var _shown: AddressDraft = AddressDraft.new()


## Plays on [param host] (tweens) with the face's [param keys], the [param lamps], the
## [param sphere] and the [param flood] rect.
func _init(host: Control, keys: Array[GlyphKey], parts: Array[Control], flood: ColorRect) -> void:
	_host = host
	_keys = keys
	_lamps = parts[0] as SealSlots
	_sphere = parts[1] as DialSphere
	_flood = flood


## Starts the sequence for [param address]: dims the face, then engages the seven glyphs one
## by one ([signal seals_set] after the last).
func start(address: GateAddress) -> void:
	_address = address
	_locked = 0
	_shown = AddressDraft.new()
	_lamps.show_draft(_shown, address.origin)
	for key: GlyphKey in _keys:
		key.set_dimmed(true)
	_lamps.set_locked(0)
	_sphere.set_mode(DialSphere.Mode.LOCKING)
	_kill()
	_tween = _host.create_tween()
	for seal: int in GateAddress.COORDINATE_COUNT:
		_tween.tween_callback(lock_seal.bind(seal)).set_delay(STEP_SECONDS)
	_tween.tween_callback(seals_set.emit).set_delay(STEP_SECONDS * 0.6)


## Engages seal [param seal]: its glyph flares on the face, its lens locks, a clunk plays.
func lock_seal(seal: int) -> void:
	if _address == null:
		return
	var glyph: int = _address.seals()[seal]
	if glyph >= 0 and glyph < _keys.size():
		_keys[glyph].engage()
	_locked = seal + 1
	if seal < AddressDraft.SEALS:
		_shown.firm[seal] = glyph
		_lamps.show_draft(_shown, _address.origin)
	_lamps.set_locked(_locked)
	var rise: float = float(seal) / float(GateAddress.COORDINATE_COUNT - 1)
	if seal < GateAddress.COORDINATE_COUNT and _host.is_inside_tree():
		Audio.play(&"gate_seal", lerpf(PITCH_LOW, PITCH_HIGH, clampf(rise, 0.0, 1.0)))


## Jumps to the end of the seven seals at once ([signal seals_set] follows).
func skip() -> void:
	if _address == null or _locked >= GateAddress.COORDINATE_COUNT:
		return
	_kill()
	for seal: int in range(_locked, GateAddress.COORDINATE_COUNT):
		lock_seal(seal)
	seals_set.emit()


## The wormhole opened: CAIRN's mark locks, the sphere flares, light floods ([signal arrived]).
func open() -> void:
	_kill()
	lock_seal(GateAddress.COORDINATE_COUNT)
	_sphere.set_mode(DialSphere.Mode.OPEN)
	_tween = _host.create_tween()
	_tween.tween_interval(MARK_SECONDS)
	_tween.tween_property(_flood, "color:a", 1.0, FLOOD_SECONDS)
	_tween.tween_callback(_end.bind(true))


## The dial fell through: the lenses flicker and go out, the face comes back ([signal failed]).
func fail() -> void:
	_kill()
	_tween = _host.create_tween()
	var flickers: int = 6
	for i: int in flickers:
		var count: int = _locked if i % 2 == 1 else 0
		_tween.tween_callback(_lamps.set_locked.bind(count)).set_delay(FAIL_SECONDS / flickers)
	_tween.tween_callback(_end.bind(false))


## Ends at once as [method open] or [method fail] would, without the light or the flicker.
func finish_now(opened: bool) -> void:
	if _address == null:
		return
	_kill()
	_flood.color.a = 0.0
	_end(opened)


## Glyphs engaged so far (seals locked).
func get_locked() -> int:
	return _locked


## True while a sequence runs.
func is_running() -> bool:
	return _address != null


func _end(opened: bool) -> void:
	_tween = null
	_address = null
	_locked = 0
	_lamps.set_locked(0)
	for key: GlyphKey in _keys:
		key.set_dimmed(false)
	_sphere.set_mode(DialSphere.Mode.REST)
	if opened:
		arrived.emit()
	else:
		failed.emit()


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
