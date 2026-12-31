class_name HorizonLayer
extends ColorRect
## The event horizon in the Ring's hole, drawn by a shader clipped to the `ring_inner`
## circle, so it fits the hole exactly at every resolution. Reads its amount, shimmer and tint
## from the [RingLayer] and moves with [HorizonMotion] (the opening's surge, the drain, the
## ripples); still when motion is reduced.
## Bible: docs/content/interface-rethink.md section 7; docs/content/presentation-and-systems.md
## section 2

var _ring: RingLayer = null
var _station: StationScene = null
var _motion: HorizonMotion = HorizonMotion.new()
var _material: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	_material.shader = preload("res://src/ui/station/gate/horizon.gdshader")
	material = _material


## Follows [param ring] over [param station].
func bind(ring: RingLayer, station: StationScene) -> void:
	_ring = ring
	_station = station


## The shader's material (for tests).
func get_shader_material() -> ShaderMaterial:
	return _material


## Starts a ripple where someone went through at [param at] (pixels, local to the station).
func ripple_at(at: Vector2) -> void:
	var radius: float = _station.radius(&"ring_inner") if _station != null else 0.0
	if radius > 0.0:
		_motion.ripples.add((at - _station.anchor(&"ring_inner")) / radius)


## The ripples running on the horizon.
func get_ripples() -> HorizonRipples:
	return _motion.ripples


func _process(delta: float) -> void:
	if _ring == null or _station == null:
		return
	_motion.advance(delta, _ring.open_amount, _ring.failure)
	_motion.send_to(_material, _ring.shimmer, _ring.look.hostile)
	visible = _ring.open_amount > 0.0
	_material.set_shader_parameter(&"centre", _station.anchor(&"ring_inner"))
	_material.set_shader_parameter(&"radius", _station.radius(&"ring_inner"))
