class_name DronePropSpec
extends RefCounted
## One thing placed in a Drone set: a kind (a name the renderer knows how to build), a place on
## the ground, a turn, a size and a colour. Pure data; later layers (rocks, trees, ruins, bones)
## add these without touching the renderer's other parts.
## Bible: docs/content/act1-locations.md section 6 (way 1, props)

## What it is (a key of DroneSetRenderer's prop builders).
var kind: StringName = &""
## Where it stands; y is the ground's height there, set by the layer that places it.
var position: Vector3 = Vector3.ZERO
## Turn about the vertical axis, in radians.
var yaw: float = 0.0
## Size in metres (x across, y high, z deep).
var size: Vector3 = Vector3.ONE
## Flat colour.
var color: Color = Color.WHITE
## The kit model it wears (DroneModels); empty for its kind's default.
var model: StringName = &""


## Returns a prop of [param prop_kind] at [param at] with [param prop_size] and [param prop_color].
static func create(
	prop_kind: StringName, at: Vector3, prop_size: Vector3, prop_color: Color
) -> DronePropSpec:
	var prop := DronePropSpec.new()
	prop.kind = prop_kind
	prop.position = at
	prop.size = prop_size
	prop.color = prop_color
	return prop


## Sets the turn about the vertical axis and returns the prop (for chaining).
func with_yaw(angle: float) -> DronePropSpec:
	yaw = angle
	return self


## Sets the kit model and returns the prop (for chaining).
func with_model(name: StringName) -> DronePropSpec:
	model = name
	return self


## The prop as plain values, for comparing two sets.
func to_array() -> Array:
	return [kind, position, snappedf(yaw, 0.0001), size, color.to_html(), model]
