class_name FilingCabinet
extends Control
## The Office's filing cabinet, in the right panel's slot (owner, 2026-12-16): six drawers,
## Documents, Locations (id worlds), Factions (M19-04), Personnel, Artefacts and Log, on a
## steel body. Unread documents stick
## up out of the Documents drawer, one sheet each. Opening a drawer asks for its folder.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## A drawer was opened: [param drawer] is one of [constant DRAWERS].
signal drawer_opened(drawer: StringName)

## Drawer ids, top to bottom.
const DRAWERS: Array[StringName] = [
	&"documents", &"worlds", &"factions", &"personnel", &"artefacts", &"log"
]
## Body tint.
const BODY: Color = Color8(84, 88, 78)
## Inset of the drawers from the body's edge, and the gap between two.
const INSET: float = 14.0
const GAP: float = 12.0

var _drawers: Dictionary[StringName, CabinetDrawer] = {}


func _init() -> void:
	name = &"FilingCabinet"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for id: StringName in DRAWERS:
		var drawer: CabinetDrawer = CabinetDrawer.new()
		drawer.name = String(id).capitalize() + "Drawer"
		drawer.label_key = StringName("DESK_DRAWER_" + String(id).to_upper())
		drawer.pressed.connect(drawer_opened.emit.bind(id))
		add_child(drawer)
		_drawers[id] = drawer
	resized.connect(_layout)


func _ready() -> void:
	for id: StringName in DRAWERS:
		HoverCard.attach(_drawers[id], "DESK_DRAWER_%s_HINT" % String(id).to_upper())


## The drawer [param id].
func get_drawer(id: StringName) -> CabinetDrawer:
	return _drawers[id]


## The drawers, top to bottom (focus order).
func get_buttons() -> Array[Button]:
	var found: Array[Button] = []
	for id: StringName in DRAWERS:
		found.append(_drawers[id])
	return found


## Sets the papers sticking out of each drawer from [param state].
func show_state(state: GameState) -> void:
	_drawers[&"documents"].sheets = DeskRules.unread_documents(state)


func _layout() -> void:
	var height: float = (size.y - INSET * 2.0 - GAP * (DRAWERS.size() - 1)) / DRAWERS.size()
	var y: float = INSET
	for id: StringName in DRAWERS:
		_drawers[id].position = Vector2(INSET, y)
		_drawers[id].size = Vector2(size.x - INSET * 2.0, height)
		y += height + GAP


func _draw() -> void:
	var body: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(body.grow(3.0), Color8(12, 13, 11))
	DeskPaint.tiled(self, body, DeskPaint.CABINET, BODY)
	draw_rect(body, Color(0, 0, 0, 0.25), false, 3.0)
