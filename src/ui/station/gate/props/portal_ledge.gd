class_name PortalLedge
extends Control
## The ledge of the portal view: the near edge of an operator's console across the bottom of
## the screen, as if the player stood at it looking out at the Ring, and the props within reach
## on it, left to right: the communicator, the mission clipboard and the Close breaker. Drawn in
## the hardware style over the 3D hall. GateDeskLayer reads the state into the props and acts on
## their presses.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal ledge)

## Height of the ledge's front face, and depth of its top surface, in pixels.
const FRONT: float = 132.0
const TOP: float = 46.0
## Where the first prop stands from the left edge, and the gap between props.
const FIRST_X: float = 196.0
const GAP: float = 34.0

var communicator: CommunicatorProp = CommunicatorProp.new()
var clipboard: ClipboardProp = ClipboardProp.new()
var breaker: BreakerProp = BreakerProp.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	communicator.name = "Communicator"
	clipboard.name = "Clipboard"
	breaker.name = "Breaker"
	for prop: LedgeProp in get_props():
		add_child(prop)
	resized.connect(_layout)
	_layout()


## The props, left to right.
func get_props() -> Array[LedgeProp]:
	return [communicator, clipboard, breaker]


## The y of the ledge's top surface where the props stand.
func surface_y() -> float:
	return size.y - FRONT - TOP * 0.35


func _layout() -> void:
	var x: float = FIRST_X
	for prop: LedgeProp in get_props():
		prop.position = Vector2(x, surface_y() - prop.size.y)
		x += prop.size.x + GAP


func _draw() -> void:
	var w: float = size.x
	var top: float = size.y - FRONT - TOP
	var shade: PackedColorArray = [
		Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.55)
	]
	draw_polygon(
		[Vector2(0, top - 120), Vector2(w, top - 120), Vector2(w, top), Vector2(0, top)], shade
	)
	var surface: PackedVector2Array = [
		Vector2(0, top), Vector2(w, top), Vector2(w, top + TOP), Vector2(0, top + TOP)
	]
	draw_polygon(surface, [Color("#2c2f32"), Color("#2c2f32"), Color("#45494d"), Color("#45494d")])
	draw_line(Vector2(0, top + 1), Vector2(w, top + 1), Color(0, 0, 0, 0.6), 2.0)
	draw_line(Vector2(0, top + TOP - 1), Vector2(w, top + TOP - 1), Color(1, 1, 1, 0.25), 2.0)
	var front: Rect2 = Rect2(-8, top + TOP, w + 16, FRONT + 8)
	RefPaint.steel_plate(self, front, false, true)
	_paint_lip(Rect2(0, top + TOP, w, 10.0))
	var stencil: Color = Color(1, 1, 1, 0.28)
	draw_string(
		RefText.LABEL,
		Vector2(FIRST_X, top + TOP + 44),
		"GATE OPERATIONS  ·  PORTAL DESK",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		22,
		stencil
	)


func _paint_lip(rect: Rect2) -> void:
	draw_rect(rect, Color8(30, 28, 22))
	var x: float = -rect.size.y
	while x < rect.size.x:
		var stripe: PackedVector2Array = [
			Vector2(x, rect.end.y),
			Vector2(x + 10.0, rect.end.y),
			Vector2(x + 10.0 + rect.size.y, rect.position.y),
			Vector2(x + rect.size.y, rect.position.y)
		]
		draw_colored_polygon(stripe, RefPaint.HAZARD_YELLOW.darkened(0.15))
		x += 24.0
