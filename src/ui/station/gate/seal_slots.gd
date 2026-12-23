class_name SealSlots
extends Control
## The alien device's address lights: eight round lenses set along the curved panel above
## the face, no numbers. Seven show the address so far (a firm glyph glows teal, a pencilled
## guess shows faint violet in a dark lens), the eighth holds CAIRN's mark, fixed, in amber.
## Pressing one of the seven clears it. While the Ring dials the lenses lock one by one,
## flaring bright. Each glyph leans with the curve, as on the face.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Composing)

## Seal [param seal] was pressed.
signal seal_pressed(seal: int)

## Lens radius as a share of the face radius.
const LENS: float = 0.09
## Lens inks: teal glow, its rim, the home mark's amber, the guess violet.
const TEAL: Color = Color8(127, 255, 228)
const TEAL_DEEP: Color = Color8(15, 61, 55)
const AMBER_DEEP: Color = Color8(70, 46, 14)
const GUESS: Color = Color8(157, 123, 255)
const DARK: Color = Color8(9, 14, 15)

var _slots: Array[Button] = []
var _icons: Array[GlyphIcon] = []
var _lit: Array[bool] = []
var _guess: Array[bool] = []
var _locked: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for seal: int in AddressDraft.SEALS + 1:
		var slot: Button = Button.new()
		slot.name = "Seal%d" % seal
		RefKeyLook.clear_boxes(slot)
		slot.focus_mode = Control.FOCUS_ALL if seal < AddressDraft.SEALS else Control.FOCUS_NONE
		slot.disabled = seal == AddressDraft.SEALS
		slot.pressed.connect(seal_pressed.emit.bind(seal))
		slot.draw.connect(_draw_slot.bind(seal))
		var icon: GlyphIcon = GlyphIcon.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		add_child(slot)
		_slots.append(slot)
		_icons.append(icon)
		_lit.append(false)
		_guess.append(false)


## Sets the lenses along the curved panel of a face of [param radius] at [param centre].
func place(centre: Vector2, radius: float) -> void:
	var side: float = maxf(HwMetrics.MIN_TARGET, radius * LENS * 2.0)
	var count: int = _slots.size()
	for seal: int in count:
		var slot: Button = _slots[seal]
		slot.custom_minimum_size = Vector2(side, side)
		slot.size = slot.custom_minimum_size
		var at: Vector2 = RadialLayout.lamp_position(seal, count, centre, radius)
		slot.position = at - slot.size * 0.5
		var icon: GlyphIcon = _icons[seal]
		icon.size = Vector2(side, side) * 0.66
		icon.position = (slot.size - icon.size) * 0.5
		icon.pivot_offset = icon.size * 0.5
		icon.rotation = RadialLayout.lamp_turn(seal, count)


## Shows [param draft] with CAIRN's mark [param origin] in the eighth lens.
func show_draft(draft: AddressDraft, origin: int) -> void:
	for seal: int in AddressDraft.SEALS:
		var glyph: int = draft.firm[seal]
		_guess[seal] = glyph < 0 and draft.pencil[seal] >= 0
		_icons[seal].glyph_index = glyph if glyph >= 0 else draft.pencil[seal]
		_lit[seal] = glyph >= 0
	_icons[AddressDraft.SEALS].glyph_index = origin
	_lit[AddressDraft.SEALS] = true
	_repaint()


## Locks the first [param count] lenses (0 unlocks all), as the Ring takes each seal.
func set_locked(count: int) -> void:
	_locked = clampi(count, 0, _slots.size())
	_repaint()


## How many lenses are locked.
func get_locked() -> int:
	return _locked


## The glyph shown in seal [param seal], or -1.
func shown_glyph(seal: int) -> int:
	return _icons[seal].glyph_index


func _repaint() -> void:
	for seal: int in _slots.size():
		_tint(seal)
		_slots[seal].queue_redraw()


func _home(seal: int) -> bool:
	return seal == AddressDraft.SEALS


func _tint(seal: int) -> void:
	var ink: Color = RefPaint.AMBER_HI if _home(seal) else Color.WHITE
	var glow: float = 0.7
	if _guess[seal]:
		ink = Color(GUESS, 0.75)
		glow = 0.0
	if seal < _locked:
		ink = AMBER_DEEP if _home(seal) else TEAL_DEEP
		glow = 0.0
	_icons[seal].glow = glow
	_icons[seal].add_theme_color_override(&"line_color", ink)
	_icons[seal].add_theme_color_override(&"star_color", ink)


func _draw_slot(seal: int) -> void:
	var slot: Button = _slots[seal]
	var c: Vector2 = slot.size * 0.5
	var r: float = minf(slot.size.x, slot.size.y) * 0.5
	var ink: Color = RefPaint.AMBER if _home(seal) else TEAL
	var lit: bool = _lit[seal] or seal < _locked
	if lit:
		var strength: float = 1.0 if seal < _locked else 0.55
		for step: int in 5:
			slot.draw_circle(c, r * (1.0 + 0.16 * step), Color(ink, 0.07 * strength))
	slot.draw_circle(c, r, DARK)
	if seal < _locked:
		_draw_lens(slot, c, r, Color.WHITE.lerp(ink, 0.5), 1.0)
	elif lit:
		_draw_lens(slot, c, r, ink, 0.45)
	var rim: Color = GUESS if _guess[seal] else (ink if lit else Color8(28, 52, 54))
	slot.draw_arc(c, r - 1.0, 0, TAU, 48, rim, 2.0, true)
	if slot.has_focus(true):
		slot.draw_arc(c, r + 3.0, 0, TAU, 48, RefPaint.AMBER_HI, 2.0, true)


## A glowing lens: [param ink] rings brightening towards the centre, [param strength] 0..1.
static func _draw_lens(item: CanvasItem, c: Vector2, r: float, ink: Color, strength: float) -> void:
	for step: int in 6:
		var share: float = 1.0 - step * 0.15
		item.draw_circle(c, r * share, Color(ink, 0.22 * strength + 0.1 * step * strength))
