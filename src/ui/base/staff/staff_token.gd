class_name StaffToken
extends RefCounted
## One person on the base plan: a small token whose shape and letter give the role
## (scientist circle S, engineer square E, analyst triangle A, soldier diamond G, medic cross
## M), at a position in plan pixels on a level. Data and drawing only; the layer places it.
## Bible: docs/content/interface-pass.md section 5 (Staff tokens)

## Radius in plan pixels.
const RADIUS: float = 5.5

## The person.
var person_id: StringName = &""
## Display name and role id.
var name: String = ""
var role: StringName = &""
## Room the person works in, &"" when unassigned.
var room_id: StringName = &""
## Level the token stands on.
var level: int = 1
## Position in plan pixels (the plan's own canvas, before zoom and pan).
var position: Vector2 = Vector2.ZERO
## Where the token belongs (walkers move [member position] toward it), and on which level.
var home: Vector2 = Vector2.ZERO
var home_level: int = 1


## The shape of [param role]: circle, square, triangle, diamond or cross.
static func shape_of(role: StringName) -> StringName:
	match role:
		&"role_scientist":
			return &"circle"
		&"role_engineer":
			return &"square"
		&"role_analyst":
			return &"triangle"
		&"role_soldier":
			return &"diamond"
		&"role_medic":
			return &"cross"
	return &"circle"


## The letter of [param role].
static func letter_of(role: StringName) -> String:
	match role:
		&"role_scientist":
			return "S"
		&"role_engineer":
			return "E"
		&"role_analyst":
			return "A"
		&"role_soldier":
			return "G"
		&"role_medic":
			return "M"
	return "?"
