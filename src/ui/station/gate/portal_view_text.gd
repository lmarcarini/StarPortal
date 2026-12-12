class_name PortalViewText
extends RefCounted
## What the portal view draws and where its camera goes (pure): the world plate at the top (the
## world's name, the open time left and a lamp saying time stands still) and the camera's place
## closed in on the Ring.
## Bible: docs/content/interface-rethink.md section 4 (Gate, The portal view)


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


## The plate's main line: "OPEN · SILL", upper case.
static func world_line(state: GameState) -> String:
	return GateMonitorText.line(state)


## Draws the world plate of [param state] into [param plate] on [param item].
static func draw_plate(item: CanvasItem, plate: Rect2, state: GameState) -> void:
	var o: Vector2 = plate.position
	var lamp: Vector2 = o + Vector2(36, plate.size.y * 0.5)
	item.draw_circle(lamp, 16.0, Color(RefPaint.AMBER, 0.25))
	item.draw_circle(lamp, 10.0, RefPaint.AMBER)
	for dx: float in [-3.5, 3.5]:
		item.draw_rect(Rect2(lamp + Vector2(dx - 1.5, -5.0), Vector2(3.0, 10.0)), RefPaint.EDGE)
	RefText.make(RefText.LABEL, 30, RefPaint.BLUE, 3.0).draw(
		item, o + Vector2(68, 38), world_line(state), "lm"
	)
	var held: String = TranslationServer.translate("PORTAL_TIME_HELD")
	RefText.make(RefText.LABEL_MEDIUM, 18, RefPaint.AMBER, 2.0).draw(
		item, o + Vector2(68, 70), held, "lm"
	)
	RefText.make(RefText.MONO_BOLD, 26, RefPaint.TEXT).draw(
		item,
		o + Vector2(plate.size.x - 24, plate.size.y * 0.5),
		GateMonitorText.time_left(state),
		"rm"
	)
