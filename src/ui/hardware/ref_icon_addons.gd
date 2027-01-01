class_name RefIconAddons
extends RefCounted
## Reference line icons for room and door addons (playtest 2026-12-10): one per
## InstallationDef.icon and for the blast door keys, and the top bar's bed. Same pen and
## units as RefIconShapes.
## Bible: docs/content/interface-reference.md section 3 (Icons)


## These icons, as {id: Callable(pen: RefPen)}.
static func drawers() -> Dictionary[StringName, Callable]:
	return {
		&"sentry": sentry,
		&"shutter": shutter,
		&"plating": plating,
		&"blast_door": blast_door,
		&"lock": lock,
		&"unlock": unlock,
		&"snowflake": snowflake,
		&"hammer": hammer,
		&"thermometer": thermometer,
		&"orbit": orbit,
		&"spectrum": spectrum,
		&"bed": bed,
		&"moon": moon,
		&"pin": pin,
		&"peaks": peaks,
		&"weather": weather,
		&"drop": drop,
		&"column": column,
		&"bulldozer": bulldozer,
		&"eraser": eraser,
		&"paper": paper,
		&"flag": flag,
		&"gem": gem,
		&"book": book,
		&"grid": grid,
	}


## A sheet with a folded corner and three lines (documents).
static func paper(p: RefPen) -> void:
	p.shape(
		[
			Vector2(-0.7, -0.95),
			Vector2(0.2, -0.95),
			Vector2(0.7, -0.45),
			Vector2(0.7, 0.95),
			Vector2(-0.7, 0.95)
		]
	)
	p.line([Vector2(0.2, -0.95), Vector2(0.2, -0.45), Vector2(0.7, -0.45)])
	for y: float in [-0.05, 0.28, 0.61]:
		p.line([Vector2(-0.38, y), Vector2(0.38, y)])


## A flag on its pole (factions).
static func flag(p: RefPen) -> void:
	p.line([Vector2(-0.65, -0.95), Vector2(-0.65, 0.95)])
	p.line(
		[
			Vector2(-0.65, -0.8),
			Vector2(0.75, -0.8),
			Vector2(0.4, -0.35),
			Vector2(0.75, 0.1),
			Vector2(-0.65, 0.1)
		]
	)


## A cut stone (artefacts).
static func gem(p: RefPen) -> void:
	p.shape(
		[
			Vector2(-0.5, -0.8),
			Vector2(0.5, -0.8),
			Vector2(0.95, -0.25),
			Vector2(0, 0.95),
			Vector2(-0.95, -0.25)
		]
	)
	p.line([Vector2(-0.95, -0.25), Vector2(0.95, -0.25)])
	p.line([Vector2(-0.35, -0.25), Vector2(0, 0.95), Vector2(0.35, -0.25)])


## A bound book with a ribbon of pages (the log).
static func book(p: RefPen) -> void:
	p.line(
		[
			Vector2(0.7, 0.55),
			Vector2(-0.45, 0.55),
			Vector2(-0.7, 0.75),
			Vector2(-0.45, 0.95),
			Vector2(0.7, 0.95),
			Vector2(0.7, -0.95),
			Vector2(-0.45, -0.95),
			Vector2(-0.7, -0.75),
			Vector2(-0.7, 0.75)
		]
	)
	p.line([Vector2(-0.25, -0.5), Vector2(0.3, -0.5)])


## A map pin: a ring on a point (the Ring site and landmarks).
static func pin(p: RefPen) -> void:
	p.ellipse(Vector2(-0.55, -0.95), Vector2(0.55, 0.15))
	p.line([Vector2(-0.48, -0.15), Vector2(0, 0.95), Vector2(0.48, -0.15)])
	p.item.draw_circle(p.at(0, -0.4), p.r * 0.16, p.ink)


## Two mountain peaks (terrain).
static func peaks(p: RefPen) -> void:
	p.line([Vector2(-1, 0.8), Vector2(-0.35, -0.5), Vector2(0.1, 0.2)])
	p.line([Vector2(-0.2, 0.8), Vector2(0.4, -0.2), Vector2(1, 0.8)])
	p.line([Vector2(-1, 0.8), Vector2(1, 0.8)])


## A sun behind a cloud (the environment).
static func weather(p: RefPen) -> void:
	p.arc(Vector2(-0.75, -0.95), Vector2(0.15, -0.05), 180.0, 360.0)
	for a: int in [200, 245, 290, 335]:
		var t: float = deg_to_rad(a)
		var c: Vector2 = Vector2(-0.3, -0.5)
		p.line([c + Vector2(cos(t), sin(t)) * 0.6, c + Vector2(cos(t), sin(t)) * 0.8])
	p.arc(Vector2(-0.7, -0.05), Vector2(0.1, 0.75), 90.0, 270.0)
	p.arc(Vector2(-0.2, -0.35), Vector2(0.6, 0.45), 180.0, 330.0)
	p.arc(Vector2(0.3, 0.05), Vector2(1.0, 0.75), 270.0, 450.0)
	p.line([Vector2(-0.3, 0.75), Vector2(0.65, 0.75)])


## A drop of water (water and biology).
static func drop(p: RefPen) -> void:
	p.line([Vector2(0, -0.95), Vector2(-0.55, 0.15)])
	p.line([Vector2(0, -0.95), Vector2(0.55, 0.15)])
	p.arc(Vector2(-0.6, -0.35), Vector2(0.6, 0.95), 0.0, 180.0)


## A classical column (ruins and writing).
static func column(p: RefPen) -> void:
	p.line([Vector2(-0.8, -0.8), Vector2(0.8, -0.8)])
	p.line([Vector2(-0.7, 0.8), Vector2(0.7, 0.8)])
	for x: float in [-0.45, 0.0, 0.45]:
		p.line([Vector2(x, -0.65), Vector2(x, 0.65)])


## A slanted eraser with its sleeve, on the line it has rubbed out.
static func eraser(p: RefPen) -> void:
	p.shape([Vector2(-0.85, 0.2), Vector2(0.15, -0.8), Vector2(0.75, -0.2), Vector2(-0.25, 0.8)])
	p.line([Vector2(-0.4, -0.25), Vector2(0.2, 0.35)])
	p.line([Vector2(-0.25, 0.8), Vector2(0.95, 0.8)])


## A bulldozer facing left: the blade and its arm, the cab, the engine and the tracks.
static func bulldozer(p: RefPen) -> void:
	p.fill(
		[
			Vector2(-1.0, -0.2),
			Vector2(-0.82, -0.2),
			Vector2(-0.74, 0.35),
			Vector2(-0.6, 0.85),
			Vector2(-1.0, 0.85),
			Vector2(-0.9, 0.4)
		]
	)
	p.solid(Vector2(-0.75, 0.3), Vector2(-0.3, 0.45))
	p.solid(Vector2(-0.4, -0.15), Vector2(0.95, 0.25))
	p.line([Vector2(0.1, -0.15), Vector2(0.18, -0.8), Vector2(0.85, -0.8), Vector2(0.85, -0.15)])
	p.line([Vector2(-0.18, -0.15), Vector2(-0.18, -0.6)])
	for x: float in [-0.15, 0.7]:
		p.item.draw_circle(p.at(x, 0.62), p.r * 0.25, p.ink, true, -1.0, true)
	p.line([Vector2(-0.15, 0.37), Vector2(0.7, 0.37)])
	p.line([Vector2(-0.15, 0.87), Vector2(0.7, 0.87)])


## A bunk seen from the side: headboard, mattress with a pillow, two legs.
static func bed(p: RefPen) -> void:
	p.line([Vector2(-0.95, -0.7), Vector2(-0.95, 0.75)])
	p.line([Vector2(-0.95, 0.35), Vector2(0.95, 0.35), Vector2(0.95, 0.75)])
	p.box(Vector2(-0.95, 0.0), Vector2(0.95, 0.35))
	p.box(Vector2(-0.75, -0.35), Vector2(-0.25, 0.0))


## A sentry's sights: a ring, four ticks and a dot.
static func sentry(p: RefPen) -> void:
	p.ellipse(Vector2(-0.7, -0.7), Vector2(0.7, 0.7))
	p.line([Vector2(0, -1), Vector2(0, -0.35)])
	p.line([Vector2(0, 0.35), Vector2(0, 1)])
	p.line([Vector2(-1, 0), Vector2(-0.35, 0)])
	p.line([Vector2(0.35, 0), Vector2(1, 0)])
	p.item.draw_circle(p.c, p.r * 0.12, p.ink)


## An iris: a ring and six blades meeting round a small opening.
static func shutter(p: RefPen) -> void:
	p.ellipse(Vector2(-1, -1), Vector2(1, 1))
	for a: int in range(0, 360, 60):
		var t: float = deg_to_rad(a)
		var rim: Vector2 = Vector2(cos(t), sin(t)) * 0.9
		var inner: Vector2 = Vector2(cos(t + 1.2), sin(t + 1.2)) * 0.25
		p.line([rim, inner])


## A riveted plate.
static func plating(p: RefPen) -> void:
	p.box(Vector2(-0.85, -0.85), Vector2(0.85, 0.85))
	for corner: Vector2 in [
		Vector2(-0.55, -0.55), Vector2(0.55, -0.55), Vector2(-0.55, 0.55), Vector2(0.55, 0.55)
	]:
		p.item.draw_circle(p.at(corner.x, corner.y), p.r * 0.1, p.ink)
	p.line([Vector2(-0.85, 0), Vector2(0.85, 0)])


## A door in its frame, crossed by hazard stripes.
static func blast_door(p: RefPen) -> void:
	p.box(Vector2(-0.8, -1), Vector2(0.8, 1))
	p.line([Vector2(-0.8, 0.1), Vector2(-0.1, -0.6)])
	p.line([Vector2(-0.8, 0.8), Vector2(0.6, -0.6)])
	p.line([Vector2(-0.1, 1), Vector2(0.8, 0.1)])


## A closed padlock.
static func lock(p: RefPen) -> void:
	p.box(Vector2(-0.7, -0.1), Vector2(0.7, 1))
	p.line([Vector2(-0.45, -0.1), Vector2(-0.45, -0.5)])
	p.line([Vector2(0.45, -0.1), Vector2(0.45, -0.5)])
	p.arc(Vector2(-0.45, -0.95), Vector2(0.45, -0.05), 180, 360)
	p.line([Vector2(0, 0.3), Vector2(0, 0.6)])


## An open padlock: the shackle lifted off one side.
static func unlock(p: RefPen) -> void:
	p.box(Vector2(-0.7, -0.1), Vector2(0.7, 1))
	p.line([Vector2(-0.45, -0.1), Vector2(-0.45, -0.5)])
	p.arc(Vector2(-0.45, -0.95), Vector2(0.45, -0.05), 180, 360)
	p.line([Vector2(0.45, -0.5), Vector2(0.45, -0.35)])
	p.line([Vector2(0, 0.3), Vector2(0, 0.6)])


## A snowflake: three crossing bars, each end with a V of barbs.
static func snowflake(p: RefPen) -> void:
	for a: int in [90, 30, 150]:
		var t: float = deg_to_rad(a)
		var d: Vector2 = Vector2(cos(t), sin(t))
		p.line([-d, d])
		for s: float in [-1.0, 1.0]:
			var fork: Vector2 = d * 0.45 * s
			var side: Vector2 = d.orthogonal() * 0.22
			var out: Vector2 = d * 0.25 * s
			p.line([fork + out + side, fork, fork + out - side])


## Four tiles: a tray opened as a grid.
static func grid(p: RefPen) -> void:
	for at: Vector2 in [
		Vector2(-0.9, -0.9), Vector2(0.15, -0.9), Vector2(-0.9, 0.15), Vector2(0.15, 0.15)
	]:
		p.solid(at, at + Vector2(0.75, 0.75))


## A hammer: a slanted handle under a square head.
static func hammer(p: RefPen) -> void:
	p.line([Vector2(-0.75, 0.85), Vector2(0.16, -0.16)])
	p.shape(
		[Vector2(0.83, -0.05), Vector2(0.55, 0.23), Vector2(-0.23, -0.55), Vector2(0.05, -0.83)]
	)


## A crescent moon, filled: resting.
static func moon(p: RefPen) -> void:
	var pts: Array[Vector2] = []
	for i: int in 25:
		var outer: float = deg_to_rad(lerpf(-60.0, -300.0, i / 24.0))
		pts.append(Vector2(cos(outer), sin(outer)) * 0.95)
	var tip: Vector2 = pts[0]
	var centre := Vector2(0.62, 0.0)
	var from: float = (pts[-1] - centre).angle()
	var to: float = (tip - centre).angle()
	for i: int in range(1, 24):
		var inner: float = lerpf(from, from + angle_difference(from, to), i / 24.0)
		pts.append(centre + Vector2.from_angle(inner) * tip.distance_to(centre))
	p.fill(pts)


## A thermometer: a tube, its bulb and the mercury.
static func thermometer(p: RefPen) -> void:
	p.line([Vector2(-0.2, 0.45), Vector2(-0.2, -0.8)])
	p.line([Vector2(0.2, 0.45), Vector2(0.2, -0.8)])
	p.arc(Vector2(-0.2, -1), Vector2(0.2, -0.6), 180, 360)
	p.ellipse(Vector2(-0.42, 0.3), Vector2(0.42, 1.0))
	p.line([Vector2(0, 0.6), Vector2(0, -0.3)])
	p.line([Vector2(0.35, -0.5), Vector2(0.6, -0.5)])
	p.line([Vector2(0.35, -0.1), Vector2(0.6, -0.1)])


## A long flight: a wide orbit round the Ring, the craft on it.
static func orbit(p: RefPen) -> void:
	p.arc(Vector2(-1, -0.6), Vector2(1, 0.6), 200, 520)
	p.ellipse(Vector2(-0.25, -0.25), Vector2(0.25, 0.25))
	p.item.draw_circle(p.at(-0.94, -0.2), p.r * 0.14, p.ink)


## A spectrum: an axis and a wave with a peak.
static func spectrum(p: RefPen) -> void:
	p.line([Vector2(-1, -0.9), Vector2(-1, 0.85), Vector2(1, 0.85)])
	(
		p
		. line(
			[
				Vector2(-0.8, 0.5),
				Vector2(-0.5, 0.2),
				Vector2(-0.25, 0.45),
				Vector2(0.05, -0.75),
				Vector2(0.3, 0.35),
				Vector2(0.6, 0.0),
				Vector2(0.95, 0.4),
			]
		)
	)
