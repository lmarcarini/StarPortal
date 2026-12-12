class_name AlienPanel
extends Control
## The alien panel, full screen over the Gate station: the alien dialling device as a
## physical object on a stone wall. Its face carries the 36 glyphs in neon, three rings of
## twelve round the centre sphere, each glyph turned to follow its ring and named nowhere; the
## curved panel above holds the seven address lenses (the eighth, CAIRN's mark, fixed). A
## pencil for guesses and the clue clip sit at the sides. A glyph flashes and fills the next
## lens; a lit glyph or a lens clears it. The sphere dials: the face dims and each glyph of the
## address flares in turn as its lens locks (DialLock), light floods the room and the panel
## gives way to the gate hall; Esc, Enter or (A) skips it. The left stick points at a glyph.
## Esc or (B) goes back, keeping what was entered.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Composing)

## The sphere asked to dial [param address].
signal dial_requested(address: GateAddress)
## The panel closed.
signal closed
## The lock sequence ended and the panel gave way to the gate hall.
signal travelled
## The seven seals are set in the lock sequence: the Ring may resolve now (end_dial follows).
signal seals_set
## The dial fell through: the lenses went out and the face is back.
signal dial_failed

## What the panel is doing: composing an address, or playing the lock sequence.
enum Phase { COMPOSE, LOCKING }

## The panel's station def (placeholder plate until the owner supplies plate 2).
const STATION_ID: StringName = &"station_alien_panel"
## Gap kept round the device, in pixels.
const MARGIN: float = 12.0
## Seconds the light takes to clear over the gate hall.
const CLEAR_SECONDS: float = 0.9
## The flood's colour.
const FLOOD: Color = Color8(214, 255, 246)
## The dial record line (S15): width and gap from the bottom left corner, in pixels.
const RECORD_WIDTH: float = 420.0
const RECORD_GAP: float = 16.0

var _simulation: Simulation = null
var _compose: AddressDraft = AddressDraft.new()
var _keys: Array[GlyphKey] = []
var _record: Label = Label.new()
var _device: AlienDevice = AlienDevice.new()
var _phase: Phase = Phase.COMPOSE
var _flood: ColorRect = ColorRect.new()
var _lock: DialLock = null
var _opened: bool = false
var _from_card: bool = false

@onready var _station: StationScene = %Station
@onready var _key_area: Control = %Keys
@onready var _dial: DialSphere = %DialKey
@onready var _lamps: SealSlots = %SealSlots
@onready var _clue: ClueClip = %ClueClip
@onready var _back: IconKey = %BackKey
@onready var _pencil: IconKey = %PencilKey


func _ready() -> void:
	add_to_group(Wire.COVER_GROUP)
	z_index = 5
	_station.setup(Registry.get_def(STATION_ID) as StationSceneDef)
	_station.visible = false
	_device.name = "Device"
	_device.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_device)
	move_child(_device, _station.get_index() + 1)
	_clue.document_changed.connect(_render)
	for glyph: int in GateAddress.GLYPH_COUNT:
		var key: GlyphKey = GlyphKey.new()
		key.name = "Glyph%02d" % glyph
		_key_area.add_child(key)
		key.setup(glyph)
		key.glyph_pressed.connect(press_glyph)
		_keys.append(key)
	_dial.pressed.connect(_on_dial)
	HoverCard.attach(_dial, "STATION_PANEL_DIAL")
	_back.icon_id = &"close"
	_back.look = IconKey.Look.STEEL
	_pencil.look = IconKey.Look.STEEL
	_back.set_help("STATION_PANEL_BACK")
	_back.pressed.connect(close)
	_pencil.icon_id = &"pencil"
	_pencil.toggle_mode = true
	_pencil.set_help("STATION_PANEL_PENCIL")
	_lamps.seal_pressed.connect(clear_seal)
	_record.name = "DialRecord"
	_record.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_record.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_record.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_record.add_theme_color_override(&"font_color", RefPaint.AMBER)
	add_child(_record)
	_flood.name = "Flood"
	_flood.color = Color(FLOOD, 0.0)
	_flood.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flood.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_flood)
	var parts: Array[Control] = [_lamps, _dial]
	_lock = DialLock.new(self, _keys, parts, _flood)
	_lock.seals_set.connect(seals_set.emit)
	_lock.arrived.connect(_arrive)
	_lock.failed.connect(_fall_through)
	resized.connect(_place_keys)
	_place_keys.call_deferred()


## Reads [param simulation] (CAIRN's mark, the clue documents).
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_compose = AddressDraft.new()
	_compose.firm = simulation.state.address_book.draft_firm.duplicate()
	_compose.pencil = simulation.state.address_book.draft_pencil.duplicate()
	_clue.setup(simulation)
	_render()


## Opens the panel; what was entered before is still there.
func open() -> void:
	show()
	if _simulation != null:
		_clue.setup(_simulation)
	_render()
	_dial.grab_focus()
	var card: HoverCard = _dial.find_child("HoverCard", false, false) as HoverCard
	if card != null:
		card.hide()


## Closes the panel, keeping the entered glyphs and guesses.
func close() -> void:
	hide()
	closed.emit()


## Presses glyph [param glyph]: a lit glyph is cleared, else it fills the next seal (in
## pencil while the pencil is down).
func press_glyph(glyph: int) -> void:
	if _phase != Phase.COMPOSE:
		return
	_compose.press(glyph, _pencil.button_pressed)
	_keep()
	_render()


## Clears seal [param seal] (firm glyph and guess).
func clear_seal(seal: int) -> void:
	if _phase != Phase.COMPOSE:
		return
	_compose.clear(seal)
	_keep()
	_render()


## Keeps the draft in the state (SetAddressDraftCommand), so it survives a save.
func _keep() -> void:
	if _simulation != null:
		_simulation.submit(SetAddressDraftCommand.create(_compose.firm, _compose.pencil))


## The draft being composed.
func get_draft() -> AddressDraft:
	return _compose


## The address the firm glyphs make with CAIRN's mark, or null while incomplete.
func get_address() -> GateAddress:
	return _compose.address(_origin())


## The key of glyph [param glyph].
func get_key(glyph: int) -> GlyphKey:
	return _keys[glyph]


## The dial record line under the keys (S15 Dial records); empty when nothing to say.
func get_record_text() -> String:
	return _record.text


## Shows a refusal from the dial on the centre key: hover reason and a shake.
func show_refusal(reason_key: String) -> void:
	var card: HoverCard = _dial.find_child("HoverCard", false, false) as HoverCard
	if card != null:
		card.set_text(reason_key)
	var tween: Tween = create_tween()
	var x: float = _dial.position.x
	for dx: float in [6.0, -6.0, 3.0, 0.0]:
		tween.tween_property(_dial, "position:x", x + dx, 0.04)


func _process(_delta: float) -> void:
	if not visible or _phase != Phase.COMPOSE:
		return
	var stick: Vector2 = Vector2(
		Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	)
	var glyph: int = RadialLayout.glyph_at_stick(stick)
	if glyph >= 0 and not _keys[glyph].has_focus():
		_keys[glyph].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _phase == Phase.LOCKING:
		if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"ui_accept"):
			_lock.skip()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


## Plays the lock sequence of the address composed (see play_dial()).
func play_lock() -> void:
	play_dial(get_address())


## Plays the lock sequence after a dial to [param address] went out (from the face, or from a
## destination card: the panel opens to show it): the face dims, each glyph of the address
## flares on the face as its lens locks, then [signal seals_set] asks the Ring to resolve and
## [method end_dial] finishes: light floods the room and the panel gives way to the gate hall
## ([signal travelled]), or the lenses go out and the face comes back ([signal dial_failed]).
## What was being composed is kept.
func play_dial(address: GateAddress) -> void:
	if _phase == Phase.LOCKING or address == null:
		return
	_from_card = not visible
	if not visible:
		open()
	_phase = Phase.LOCKING
	_lock.start(address)


## Ends the lock sequence: the Ring locked ([param opened]) or the dial fell through.
func end_dial(opened: bool) -> void:
	if _phase != Phase.LOCKING:
		return
	_opened = opened
	if opened:
		_lock.open()
	else:
		_lock.fail()


## Ends the lock sequence at once, as if it had played out (the Ring resolves first).
func finish_lock() -> void:
	if _phase != Phase.LOCKING:
		return
	_lock.skip()
	if _phase == Phase.LOCKING:
		_lock.finish_now(_opened)


## True while the lock sequence plays.
func is_locking() -> bool:
	return _phase == Phase.LOCKING


## The lock sequence.
func get_lock() -> DialLock:
	return _lock


func _arrive() -> void:
	_phase = Phase.COMPOSE
	_flood.color.a = 0.0
	_clear_light()
	close()
	_render()
	travelled.emit()


func _fall_through() -> void:
	_phase = Phase.COMPOSE
	_render()
	show_refusal("PORTAL_DIAL_FELL_THROUGH")
	dial_failed.emit()
	if _from_card:
		close()


## The flood of light clearing over whatever is under the panel.
func _clear_light() -> void:
	var host: Node = get_parent()
	if host == null or not is_inside_tree():
		return
	var light: ColorRect = ColorRect.new()
	light.name = "ArrivalLight"
	light.color = FLOOD
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.z_index = z_index
	host.add_child(light)
	light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween: Tween = light.create_tween()
	tween.tween_property(light, "color:a", 0.0, CLEAR_SECONDS)
	tween.tween_callback(light.queue_free)


func _place_keys() -> void:
	if not is_node_ready():
		return
	var device: Vector3 = RadialLayout.device_in(key_area())
	var centre: Vector2 = Vector2(device.x, device.y)
	var radius: float = device.z
	var base: float = HwMetrics.target(self, Vector2(GlyphKey.SIDE, GlyphKey.SIDE)).x
	var side: float = maxf(GlyphKey.MIN_SIDE, RadialLayout.key_side(radius, base))
	_device.place(centre, radius, AddressDraft.SEALS + 1)
	_lamps.place(centre, radius)
	for key: GlyphKey in _keys:
		key.custom_minimum_size = Vector2(side, side)
		key.size = key.custom_minimum_size
		var at: Vector2 = RadialLayout.position_of(key.get_glyph(), centre, radius)
		key.position = at - key.size * 0.5
	var sphere: float = radius * RadialLayout.SPHERE * 2.0
	_dial.custom_minimum_size = Vector2(sphere, sphere)
	_dial.size = _dial.custom_minimum_size
	_dial.position = centre - _dial.size * 0.5
	_record.size = Vector2(RECORD_WIDTH, size.y * 0.25)
	_record.position = Vector2(RECORD_GAP, size.y - RECORD_GAP - _record.size.y)


## The free area the device fits in: right of the side keys, left of the clue clip, inside
## the top and bottom edges.
func key_area() -> Rect2:
	var top: float = MARGIN
	var left: float = _pencil.position.x + _pencil.size.x + MARGIN
	var right: float = _clue.position.x - MARGIN
	return Rect2(left, top, maxf(0.0, right - left), maxf(0.0, size.y - MARGIN - top))


func _render() -> void:
	if not is_node_ready() or _phase == Phase.LOCKING:
		return
	var seen: PackedInt32Array = PackedInt32Array()
	if _simulation != null:
		var clipped_id: StringName = _clue.get_document_id()
		var clipped: DocumentDef = null
		if not clipped_id.is_empty():
			clipped = Registry.get_def(clipped_id) as DocumentDef
		seen = GlyphFrequency.marked(_simulation.state, clipped)
	for key: GlyphKey in _keys:
		key.set_lit(_compose.has(key.get_glyph()))
		key.set_guess(_compose.pencil.has(key.get_glyph()))
		key.set_marked(seen.has(key.get_glyph()))
	_lamps.show_draft(_compose, _origin())
	_dial.set_charge(AddressDraft.SEALS - _compose.firm.count(-1), AddressDraft.SEALS)
	_record.text = ""
	if _simulation != null:
		_record.text = DialRecordText.record_line(_simulation.state, get_address())


func _origin() -> int:
	if _simulation == null or _simulation.state.galaxy == null:
		return -1
	return _simulation.state.galaxy.home().origin_glyph


func _on_dial() -> void:
	if _phase != Phase.COMPOSE:
		return
	var address: GateAddress = get_address()
	if address == null:
		show_refusal("GATE_REASON_INCOMPLETE")
		return
	dial_requested.emit(address)
