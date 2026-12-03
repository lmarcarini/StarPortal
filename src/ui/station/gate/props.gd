class_name Props
extends RefCounted
## Code-drawn props for floor cues: the Drone (M11-05; it replaced the MOTH, the canister and
## the pole camera arm) and a crate.
## Bible: docs/content/interface-rethink.md section 2 (Show it happening)

## Prop kinds.
enum Kind { DRONE, CRATE }

const _STEEL: Color = Color("#8e8b80")


## Draws prop [param kind] as [param pose] says (its base at pose.at).
static func draw(ci: CanvasItem, kind: Kind, pose: ActorPose) -> void:
	var at: Vector2 = pose.at
	var alpha: float = pose.alpha
	var scale: float = pose.scale
	var s: float = 24.0 * scale
	var steel: Color = Color(_STEEL, alpha)
	match kind:
		Kind.DRONE:
			_draw_drone(ci, at + Vector2(0, -s * 1.4), s, steel)
		Kind.CRATE:
			var r: Rect2 = Rect2(at + Vector2(-s * 0.6, -s), Vector2(s * 1.2, s))
			ci.draw_rect(r, Color(Color("#7a5a32"), alpha))
			ci.draw_rect(r, Color(0, 0, 0, 0.5 * alpha), false, 2.0)


## The Drone seen from the side, hovering at [param at]: a body, two arms and their rotors, the
## camera under it, in [param colour].
static func _draw_drone(ci: CanvasItem, at: Vector2, s: float, colour: Color) -> void:
	ci.draw_rect(Rect2(at + Vector2(-s * 0.35, -s * 0.15), Vector2(s * 0.7, s * 0.3)), colour)
	for side: float in [-1.0, 1.0]:
		var tip: Vector2 = at + Vector2(side * s, -s * 0.25)
		ci.draw_line(at, tip, colour, maxf(1.0, s * 0.1))
		ci.draw_line(
			tip + Vector2(-s * 0.4, 0), tip + Vector2(s * 0.4, 0), colour, maxf(1.0, s * 0.08)
		)
	ci.draw_circle(at + Vector2(0, s * 0.25), s * 0.12, colour)
