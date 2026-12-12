class_name PortalConsole
extends Control
## The portal console: a heavy control panel across the bottom of the portal view, as if the
## player stood at it looking out at the Ring. Its face holds four bays, left to right:
## communications (CommsBay), the mission (MissionBay), the horizon cut-off (CutoffBay) and the
## drone bay (DroneBay), with a vented apron below and a hazard lip at the foot. Painted in 2D
## over the 3D hall. GateDeskLayer reads the state into the bays and acts on their presses.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal console)

## Heights, in pixels: the face (where the bays sit), the top rail over it and the apron below.
const FACE: float = 236.0
const RAIL: float = 22.0
const APRON: float = 96.0
## Gaps around and between the bays.
const MARGIN: float = 40.0
const GAP: float = 18.0

var comms: CommsBay = CommsBay.new()
var mission: MissionBay = MissionBay.new()
var cutoff: CutoffBay = CutoffBay.new()
var drone: DroneBay = DroneBay.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	comms.name = "Comms"
	mission.name = "Mission"
	cutoff.name = "Cutoff"
	drone.name = "Drone"
	for bay: ConsoleBay in get_bays():
		add_child(bay)
	resized.connect(_layout)
	_layout()


## The bays, left to right.
func get_bays() -> Array[ConsoleBay]:
	return [comms, mission, cutoff, drone]


## The y of the console's top edge.
func top_y() -> float:
	return size.y - APRON - FACE - RAIL


func _layout() -> void:
	var total: float = GAP * 3.0
	for bay: ConsoleBay in get_bays():
		total += bay.size.x
	var x: float = (size.x - total) * 0.5
	var y: float = top_y() + RAIL + 18.0
	for bay: ConsoleBay in get_bays():
		bay.position = Vector2(x, y)
		x += bay.size.x + GAP


func _draw() -> void:
	var w: float = size.x
	var top: float = top_y()
	var fade: PackedColorArray = [
		Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.6)
	]
	draw_polygon(
		[Vector2(0, top - 90), Vector2(w, top - 90), Vector2(w, top), Vector2(0, top)], fade
	)
	var rail: Rect2 = Rect2(0, top, w, RAIL)
	RefPaint.gradient(self, rail, 0.0, [Color8(84, 88, 91), Color8(44, 46, 48)])
	draw_line(Vector2(0, top + 1), Vector2(w, top + 1), Color(1, 1, 1, 0.3), 2.0)
	var face: Rect2 = Rect2(0, top + RAIL, w, FACE)
	RefPaint.gradient(self, face, 0.0, [Color8(30, 32, 34), Color8(20, 21, 22)])
	RefPaint.grain(self, face, 1.5)
	var apron: Rect2 = Rect2(0, face.end.y, w, APRON)
	RefPaint.gradient(self, apron, 0.0, [Color8(24, 25, 27), Color8(10, 10, 11)])
	draw_line(Vector2(0, apron.position.y), Vector2(w, apron.position.y), Color(0, 0, 0, 0.8), 3.0)
	for bay: ConsoleBay in get_bays():
		var vent: Rect2 = Rect2(bay.position.x + 40, apron.position.y + 22, bay.size.x - 80, 40)
		PanelPaint.vent(self, vent)
	_paint_lip(Rect2(0, size.y - 10.0, w, 10.0))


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
		draw_colored_polygon(stripe, RefPaint.HAZARD_YELLOW.darkened(0.2))
		x += 24.0
