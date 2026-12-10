class_name RadialLayout
extends RefCounted
## Where each of the 36 glyph keys sits on the alien device's face: three rings of twelve
## round the centre sphere, glyph i on ring i / 12 at slot i % 12, slot 0 at the top,
## clockwise, each glyph turned to follow its ring. The place of a glyph never changes. Also
## gives the device's proportions (face, body, the curved address panel above it) and maps a
## stick direction to a key. Pure.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Composing)

## Keys per ring.
const PER_RING: int = 12
## Rings.
const RINGS: int = 3
## Ring radii as a share of the face radius, inner to outer.
const RADII: Array[float] = [0.46, 0.666, 0.862]
## Largest key side as a share of the face radius (the inner ring's neighbour spacing is
## about 0.24 of it).
const SIDE_SHARE: float = 0.2
## Radius of the centre sphere, as a share of the face radius.
const SPHERE: float = 0.285
## Radius of the device's body (the bronze rim round the face), as a share of the face radius.
const BODY: float = 1.064
## Inner and outer radius of the curved address panel, as shares of the face radius, and its
## half span either side of the top, in radians.
const ARC_IN: float = 1.02
const ARC_OUT: float = 1.28
const ARC_HALF: float = 0.768
## Radius the seal lamps sit on, as a share of the face radius, and the angle between two.
const LAMP_RING: float = 1.166
const LAMP_STEP: float = 0.185
## Room below the centre kept for the bottom ring of keys, as a share of the face radius.
const BELOW: float = 0.98
## Stick length below which it points at nothing.
const DEADZONE: float = 0.3


## Ring of glyph [param glyph], 0 inner to 2 outer.
static func ring_of(glyph: int) -> int:
	return glyph / PER_RING


## Slot of glyph [param glyph] on its ring, 0 at the top, clockwise.
static func slot_of(glyph: int) -> int:
	return glyph % PER_RING


## Angle in radians of slot [param slot] (0 is straight up, growing clockwise on screen).
static func angle_of(slot: int, ring: int) -> float:
	var stagger: float = 0.5 if ring == 1 else 0.0
	return -PI / 2.0 + TAU * (float(slot) + stagger) / PER_RING


## Turn in radians of glyph [param glyph] on its ring (0 at the top, the glyph's foot
## towards the centre).
static func turn_of(glyph: int) -> float:
	return angle_of(slot_of(glyph), ring_of(glyph)) + PI / 2.0


## Centre of seal lamp [param seal] of [param seals] on a face of [param radius] centred at
## [param centre]: spread evenly along the curved panel, the middle one at the top.
static func lamp_position(seal: int, seals: int, centre: Vector2, radius: float) -> Vector2:
	var turn: float = lamp_turn(seal, seals)
	return centre + Vector2.from_angle(turn - PI / 2.0) * radius * LAMP_RING


## Turn in radians of seal lamp [param seal] of [param seals] (0 at the top).
static func lamp_turn(seal: int, seals: int) -> float:
	return (float(seal) - float(seals - 1) * 0.5) * LAMP_STEP


## Face radius and centre of the largest device that fits in [param area]: the curved panel
## touches the top, the keys stay clear of the bottom and the sides. x, y centre; z radius.
static func device_in(area: Rect2) -> Vector3:
	var radius: float = minf(area.size.y / (ARC_OUT + BELOW), area.size.x * 0.5 / BODY)
	var centre: Vector2 = Vector2(area.get_center().x, area.position.y + radius * ARC_OUT)
	return Vector3(centre.x, centre.y, maxf(0.0, radius))


## Centre of glyph [param glyph]'s key, for a panel centred at [param centre] of radius
## [param radius].
static func position_of(glyph: int, centre: Vector2, radius: float) -> Vector2:
	var ring: int = ring_of(glyph)
	return centre + Vector2.from_angle(angle_of(slot_of(glyph), ring)) * radius * RADII[ring]


## The glyph a stick at [param stick] points at, or -1 inside the deadzone. The direction
## picks the slot; the length picks the ring (short inner, long outer).
static func glyph_at_stick(stick: Vector2) -> int:
	var length: float = stick.length()
	if length < DEADZONE:
		return -1
	var ring: int = 0
	if length > 0.92:
		ring = 2
	elif length > 0.62:
		ring = 1
	var stagger: float = 0.5 if ring == 1 else 0.0
	var turns: float = fposmod(stick.angle() + PI / 2.0, TAU) / TAU * PER_RING - stagger
	var slot: int = posmod(roundi(turns), PER_RING)
	return ring * PER_RING + slot


## Side of a glyph key on a panel of [param radius]: [param base], shrunk so neighbours on the
## inner ring and keys on the next ring never touch.
static func key_side(radius: float, base: float) -> float:
	return minf(base, radius * SIDE_SHARE)
