class_name RingHub
extends Control
## The half Ring at the bottom of the screen: our own Ring, with the time and the date in its
## middle and the stored charge as a blue arc inside it. While the Gate works (dialling, open,
## incoming) the Ring's inside turns blue and the date gives way to what it does; the hover says
## where to. The top clamp is DIAL: lit once the charge is enough for the address chosen at the
## Gate; it and the middle open the Gate. The arc turns red when that address needs more than the
## capacitors hold even full. The four station discs are [StationKeys]. Reads the
## state only.
## Bible: docs/content/interface-reference.md section 4 (the Ring overlay)

## The player pressed DIAL or the middle of the Ring.
signal gate_requested

const PICTURE: Texture2D = preload("res://art/ui/ring/ring_hub.png")
## Radius and width of the charge arc, in pixels.
const ARC_R: float = 86.0
const ARC_WIDTH: float = 7.0
const _INSIDE_R: float = 92.0
const _DIAL_AT: Vector2 = Vector2(0, -136)

## The top clamp.
var dial_key: Button = Button.new()
## The middle of the Ring (the charge).
var charge_key: Button = Button.new()

var _state: GameState = null
var _ready_to_dial: bool = false
var _need_mwh: float = -1.0
var _dial_card: HoverCard = null
var _charge_card: HoverCard = null


func _init() -> void:
	name = &"RingHub"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var centre: Vector2 = RingLayout.CENTRE
	_set_up(charge_key, Rect2(centre - Vector2(76, 74), Vector2(152, 84)))
	_set_up(dial_key, Rect2(centre + _DIAL_AT - Vector2(17, 16), Vector2(34, 32)))
	charge_key.name = &"ChargeKey"
	dial_key.name = &"DialKey"


func _ready() -> void:
	_dial_card = HoverCard.attach(dial_key, "RING_DIAL_HINT")
	_charge_card = HoverCard.attach(charge_key, "FRAME_CHARGE_HINT")


## Shows [param state]; [param lamp] is the charge lamp (lit: enough to dial), [param hint]
## the hover line of the charge and [param need] the MWh a dial needs (below 0: not known yet).
func show_state(state: GameState, lamp: ChargeLamp.Look, hint: String, need: float = -1.0) -> void:
	_state = state
	_need_mwh = need if lamp != ChargeLamp.Look.NONE else -1.0
	_ready_to_dial = lamp == ChargeLamp.Look.LIT
	if _charge_card != null:
		var lines: PackedStringArray = [
			"%s: %s MWh" % [tr(&"RING_CHARGE"), charge_text()], tr(hint)
		]
		if state != null and GateText.is_active(state):
			lines.insert(0, GateText.line(state))
		var drain: String = drain_text()
		if not drain.is_empty():
			lines.append(drain)
		_charge_card.set_text("\n".join(lines))
	queue_redraw()


## Stored charge over capacity, 0 to 1.
func charge_share() -> float:
	if _state == null:
		return 0.0
	var capacity: float = PowerRules.capacity_mwh(_state)
	return 0.0 if capacity <= 0.0 else clampf(_state.power.stored_mwh / capacity, 0.0, 1.0)


## Where on the arc the charge a dial needs is marked, 0 to 1; -1 when it is not known.
func need_share() -> float:
	if _state == null or _need_mwh < 0.0:
		return -1.0
	return clampf(_need_mwh / maxf(PowerRules.capacity_mwh(_state), 1.0), 0.0, 1.0)


## Whether the dial needs more than the capacitors hold when full (the arc is red then).
func is_over_capacity() -> bool:
	return _state != null and ChargeLamp.is_over_capacity(_state, _need_mwh)


## What the open wormhole takes from the charge each hour; "" while it takes nothing.
func drain_text() -> String:
	if _state == null or _state.gate.mode != GateState.RingMode.LOCKED:
		return ""
	if _state.gate.is_incoming_lock():
		return ""
	return tr(&"RING_DRAIN").format({"n": roundi(PowerRules.drain_mw(_state))})


## Shows the DIAL key on the top clamp ([param on]), or leaves the clamp to the Gate's own key.
func show_dial_key(on: bool) -> void:
	dial_key.visible = on
	queue_redraw()


## "214/400".
func charge_text() -> String:
	return "" if _state == null else TopBarText.charge_text(_state)


## Whether DIAL is lit.
func is_ready_to_dial() -> bool:
	return _ready_to_dial


## The buttons in focus order.
func get_buttons() -> Array[Button]:
	return [dial_key, charge_key]


func _set_up(key: Button, rect: Rect2) -> void:
	key.position = rect.position
	key.size = rect.size
	key.focus_mode = Control.FOCUS_ALL
	RefKeyLook.clear_boxes(key)
	key.pressed.connect(gate_requested.emit)
	for event: Signal in [key.mouse_entered, key.mouse_exited, key.focus_entered, key.focus_exited]:
		event.connect(queue_redraw)
	add_child(key)


func _draw() -> void:
	var centre: Vector2 = RingLayout.CENTRE
	var working: bool = _state != null and GateText.is_active(_state)
	draw_circle(centre, _INSIDE_R + 3.0, Color8(9, 12, 15) if not working else Color8(10, 32, 54))
	if working and _state.gate.mode == GateState.RingMode.LOCKED:
		_draw_horizon(centre)
	_draw_charge(centre)
	draw_texture_rect(PICTURE, Rect2(Vector2.ZERO, Vector2(496, 266) * RingLayout.SCALE), false)
	_draw_dial(centre)
	if _state != null:
		_draw_words(centre, working)


func _draw_horizon(centre: Vector2) -> void:
	for i: int in 30:
		var ink: Color = Color8(16, 64, 116).lerp(Color8(70, 160, 230), i / 29.0)
		draw_circle(centre, 80.0 * (1.0 - i * 0.031), Color(ink, 0.1), true, -1.0, true)


func _draw_charge(centre: Vector2) -> void:
	draw_arc(centre, ARC_R, PI, TAU, 72, RingPaint.CHARGE_EMPTY, ARC_WIDTH + 1.5, true)
	_draw_need(centre)
	var share: float = charge_share()
	if share <= 0.0:
		return
	var to: float = PI + PI * share
	var is_over: bool = is_over_capacity()
	var glow: Color = Color(RefPaint.RED if is_over else RingPaint.CHARGE_GLOW, 0.14)
	for i: int in 4:
		draw_arc(centre, ARC_R, PI, to, 72, glow, 18.0 - i * 3.0, true)
	var ink: Color = RingPaint.CHARGE_SHORT if is_over else RingPaint.CHARGE
	draw_arc(centre, ARC_R, PI, to, 72, ink, ARC_WIDTH, true)


## A mark across the arc at the charge the chosen dial needs, drawn last of all.
func _draw_need(centre: Vector2) -> void:
	var share: float = need_share()
	if share < 0.0:
		return
	var way: Vector2 = Vector2.from_angle(PI + PI * share)
	var ink: Color = RingPaint.CHARGE if _ready_to_dial else RefPaint.AMBER_HI
	if is_over_capacity():
		ink = RefPaint.RED
	draw_line(centre + way * (ARC_R - 14.0), centre + way * (ARC_R - 5.0), ink, 4.0, true)


func _draw_dial(centre: Vector2) -> void:
	var at: Vector2 = centre + _DIAL_AT
	var hot: bool = dial_key.is_hovered() or dial_key.has_focus(true)
	if _ready_to_dial:
		RingPaint.glow(self, at, 16.0, RingPaint.CHARGE_GLOW)
		draw_rect(Rect2(at - Vector2(2, 6), Vector2(4, 12)), RingPaint.CHARGE)
	if hot:
		RingPaint.name_over(self, at - Vector2(0, 26), tr(&"RING_DIAL").capitalize())


func _draw_words(centre: Vector2, working: bool) -> void:
	var tick: int = _state.clock.tick
	var time: RefText = RefText.make(RefText.LABEL, 36, RefPaint.TEXT, 1.0)
	time.draw_soft(self, centre + Vector2(0, -46), ClockText.time_text(tick), "mm")
	var small: RefText = RefText.make(RefText.LABEL_MEDIUM, 17, Color8(200, 192, 170))
	var words: String = ClockText.date_text(tick)
	if working:
		var is_open: bool = GateText.status_of(_state) == TopBarText.GATE_OPEN
		small = small.tinted(RingPaint.CHARGE if is_open else RefPaint.AMBER_HI)
		words = GateText.line(_state).get_slice(" · ", 0)
		words = ("%s %s" % [words, GateText.time_left(_state)]).strip_edges()
	small.draw_soft(self, centre + Vector2(0, -18), RefFit.clipped(small, words, 150.0), "mm")
	if charge_key.has_focus(true):
		draw_arc(centre, 78.0, PI, TAU, 48, RefPaint.AMBER_HI, 2.0, true)
