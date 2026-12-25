class_name GateRoomSet
extends RoomSet
## The Gate Room: the Ring standing on its ramp against the back wall.
## Bible: docs/content/interface-pass.md section 5 (Camera inset)

## Radius of the Ring's glyph band here, in metres: the whole Ring fits in the picture.
const RING_RADIUS: float = 2.2

## The Ring: the Gate hall's own model ([method Ring3DBuild.shared]).
var ring: MeshInstance3D = null


func _init() -> void:
	super()
	room_size = Vector2(12, 10)
	wall_height = 6.0


func _build_props(props: Node3D) -> void:
	ring = MeshInstance3D.new()
	ring.mesh = Ring3DBuild.shared()
	ring.name = &"Ring"
	ring.position = Vector3(0, 2.45, -3.6)
	ring.scale = Vector3.ONE * (RING_RADIUS / RingMesh.R_OUT)
	props.add_child(ring)
	props.add_child(SetKit.box(Vector3(2.4, 0.3, 3.0), Vector3(0, 0.15, -1.2), SetKit.METAL))
