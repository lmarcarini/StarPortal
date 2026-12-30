class_name PortalViewText
extends RefCounted
## What the portal view draws and where its camera goes (pure): the world plate at the top (the
## world's name and a pause lamp: time stands still) and the camera's place
## closed in on the Ring.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal view)

## The plate's main line: its size, and its gaps from the plate's edges (the lamp is on the left).
const LINE_SIZE: int = 34
const TEXT_LEFT: float = 68.0
const TEXT_RIGHT: float = 24.0


## The camera of [param def] moved [param share] of the way towards its target and dropped
## [param drop] metres, still looking at the Ring (from the transform [param from]).
static func closer(
	from: Transform3D, def: StationSceneDef, share: float, drop: float
) -> Transform3D:
	if def == null:
		return from
	var target: Vector3 = def.camera_target - Vector3(0, drop, 0)
	var eye: Vector3 = from.origin.lerp(def.camera_target, share) - Vector3(0, drop, 0)
	return Transform3D(Basis.IDENTITY, eye).looking_at(target, Vector3.UP)


## The plate's main line: "OPEN · SILL", upper case; "GUARDED · SILL" when the far side is held
## (the red horizon).
static func world_line(state: GameState) -> String:
	if is_guarded(state):
		var world: String = AddressBookText.name_of_world(state.gate.connected_world_id, state)
		return TranslationServer.translate(&"PORTAL_GUARDED").format({"world": world.to_upper()})
	return GateText.line(state)


## True while the open wormhole leads to a guarded world.
static func is_guarded(state: GameState) -> bool:
	return state.gate.mode == GateState.RingMode.LOCKED and state.gate.is_hostile


## What the plate says: the world line, or that the wormhole is collapsing.
## [param outcome] is what came of a call (a translation key), "" for none.
static func plate_line(state: GameState, outcome: String = "") -> String:
	if not outcome.is_empty():
		return TranslationServer.translate(outcome)
	if state.gate.has_incoming():
		return TranslationServer.translate(&"PORTAL_INCOMING")
	if InstabilityRules.is_collapsing(state):
		return TranslationServer.translate(&"PORTAL_COLLAPSING")
	return world_line(state)


## Draws the world plate of [param state] into [param plate] on [param item]; [param outcome] as in
## plate_line().
static func draw_plate(
	item: CanvasItem, plate: Rect2, state: GameState, outcome: String = ""
) -> void:
	var o: Vector2 = plate.position
	var lamp: Vector2 = o + Vector2(36, plate.size.y * 0.5)
	item.draw_circle(lamp, 16.0, Color(RefPaint.AMBER, 0.25))
	item.draw_circle(lamp, 10.0, RefPaint.AMBER)
	for dx: float in [-3.5, 3.5]:
		item.draw_rect(Rect2(lamp + Vector2(dx - 1.5, -5.0), Vector2(3.0, 10.0)), RefPaint.EDGE)
	var alarm: bool = InstabilityRules.is_collapsing(state) or is_guarded(state)
	alarm = alarm or state.gate.has_incoming() or not outcome.is_empty()
	var ink: Color = RefPaint.RED if alarm else RefPaint.BLUE
	var line: String = plate_line(state, outcome)
	var room: float = plate.size.x - TEXT_LEFT - TEXT_RIGHT
	RefText.make(RefText.LABEL, line_size(line, room), ink, 3.0).draw_soft(
		item, o + Vector2(TEXT_LEFT, plate.size.y * 0.5), line, "lm"
	)


## The font size that fits [param line] in [param room] pixels: LINE_SIZE, or less for a long name.
static func line_size(line: String, room: float) -> int:
	var px: int = LINE_SIZE
	while px > 12 and RefText.make(RefText.LABEL, px, RefPaint.BLUE, 3.0).width(line) > room:
		px -= 1
	return px
