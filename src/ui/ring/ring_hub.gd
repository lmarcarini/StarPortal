class_name RingHub
extends Control
## The half Ring at the bottom of the screen: our own Ring, with the time and the date in its
## middle and the stored charge as a blue arc inside it. While the Gate works (dialling, open,
## incoming) the arc's middle says so and the Ring's inside turns blue. The top clamp is DIAL: lit
## once the charge is enough for the address chosen at the Gate; it and the middle open the Gate.
## The four station clamps are [StationKeys]. Reads the state only.
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)

## The player pressed DIAL or the middle of the Ring.
signal gate_requested

const PICTURE: Texture2D = preload("res://art/ui/ring/ring_hub.png")
## Radius and width of the charge arc, in pixels.
const ARC_R: float = 143.0
const ARC_WIDTH: float = 11.0
const _INSIDE_R: float = 152.0
const _DIAL_AT: Vector2 = Vector2(0, -226)

## The top clamp.
var dial_key: Button = Button.new()
## The middle of the Ring (the charge).
var charge_key: Button = Button.new()

var _state: GameState = null
var _ready_to_dial: bool = false
var _dial_card: HoverCard = null
var _charge_card: HoverCard = null


func _init() -> void:
	name = &"RingHub"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var centre: Vector2 = RingLayout.CENTRE
	_set_up(charge_key, Rect2(centre - Vector2(130, 110), Vector2(260, 126)))
	_set_up(dial_key, Rect2(centre + _DIAL_AT - Vector2(28, 20), Vector2(56, 40)))
	charge_key.name = &"ChargeKey"
	dial_key.name = &"DialKey"


func _ready() -> void:
	_dial_card = HoverCard.attach(dial_key, "RING_DIAL_HINT")
	_charge_card = HoverCard.attach(charge_key, "FRAME_CHARGE_HINT")


## Shows [param state]; [param lamp] is the charge lamp (lit: enough to dial) and [param hint]
## the hover line of the charge.
func show_state(state: GameState, lamp: ChargeLamp.Look, hint: String) -> void:
	_state = state
	_ready_to_dial = lamp == ChargeLamp.Look.LIT
	if _charge_card != null:
		_charge_card.set_text("%s: %s MWh\n%s" % [tr(&"RING_CHARGE"), charge_text(), tr(hint)])
	queue_redraw()


## Stored charge over capacity, 0 to 1.
func charge_share() -> float:
	if _state == null:
		return 0.0
	var capacity: float = PowerRules.capacity_mwh(_state)
	return 0.0 if capacity <= 0.0 else clampf(_state.power.stored_mwh / capacity, 0.0, 1.0)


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
	var working: bool = _state != null and GateMonitor.is_active(_state)
	draw_circle(centre, _INSIDE_R + 6.0, Color8(9, 12, 15) if not working else Color8(10, 32, 54))
	if working and _state.gate.mode == GateState.RingMode.LOCKED:
		_draw_horizon(centre)
	_draw_charge(centre)
	draw_texture_rect(PICTURE, Rect2(0, 0, 496, 266), false)
	_draw_dial(centre)
	if _state != null:
		_draw_words(centre, working)


func _draw_horizon(centre: Vector2) -> void:
	for i: int in 30:
		var ink: Color = Color8(16, 64, 116).lerp(Color8(70, 160, 230), i / 29.0)
		draw_circle(centre, 132.0 * (1.0 - i * 0.031), Color(ink, 0.1), true, -1.0, true)


func _draw_charge(centre: Vector2) -> void:
	draw_arc(centre, ARC_R, PI, TAU, 72, RingPaint.CHARGE_EMPTY, ARC_WIDTH + 2.0, true)
	var share: float = charge_share()
	if share <= 0.0:
		return
	var to: float = PI + PI * share
	for i: int in 4:
		draw_arc(
			centre, ARC_R, PI, to, 72, Color(RingPaint.CHARGE_GLOW, 0.14), 28.0 - i * 5.0, true
		)
	draw_arc(centre, ARC_R, PI, to, 72, RingPaint.CHARGE, ARC_WIDTH, true)


func _draw_dial(centre: Vector2) -> void:
	var at: Vector2 = centre + _DIAL_AT
	var hot: bool = dial_key.is_hovered() or dial_key.has_focus(true)
	if _ready_to_dial:
		RingPaint.glow(self, at, 22.0, RingPaint.CHARGE_GLOW)
		draw_rect(Rect2(at - Vector2(2.5, 10), Vector2(5, 19)), RingPaint.CHARGE)
	if _ready_to_dial or hot:
		var ink: Color = RingPaint.CHARGE if _ready_to_dial else RefPaint.TEXT
		var style: RefText = RefText.make(RefText.LABEL, 22, ink, 2.0)
		style.draw_soft(self, at - Vector2(0, 38), tr(&"RING_DIAL"), "mm")


func _draw_words(centre: Vector2, working: bool) -> void:
	var tick: int = _state.clock.tick
	var time: RefText = RefText.make(RefText.LABEL, 46, RefPaint.TEXT, 1.0)
	time.draw_soft(self, centre + Vector2(0, -86), ClockPlate.time_text(tick), "mm")
	var small: RefText = RefText.make(RefText.LABEL_MEDIUM, 21, Color8(200, 192, 170), 1.0)
	small.draw_soft(self, centre + Vector2(0, -50), ClockPlate.date_text(tick), "mm")
	if working:
		var is_open: bool = GateMonitorText.status_of(_state) == TopBarText.GATE_OPEN
		var ink: Color = RingPaint.CHARGE if is_open else RefPaint.AMBER_HI
		var style: RefText = RefText.make(RefText.LABEL, 19, ink, 1.0)
		var line: String = RefFit.clipped(style, GateMonitorText.line(_state), 240.0)
		style.draw_soft(self, centre + Vector2(0, -23), line, "mm")
		style.draw_soft(self, centre + Vector2(0, 1), GateMonitorText.time_left(_state), "mm")
	if charge_key.has_focus(true):
		draw_arc(centre, 128.0, PI, TAU, 48, RefPaint.AMBER_HI, 2.0, true)
