class_name DroneLaunchPath
extends RefCounted
## Where the Drone is seen flying when it launches (DroneScreen.launch_source,
## docs/content/location-record.md section 4, Step 3): from its station in the 3D hall
## (DroneStation3D), or on the flat plate from the DRONE key (the portal view's rail's or the
## station's), into the open Ring, in screen space. Reads the controls and the hall only.
## Bible: docs/content/location-record.md section 4 (Step 3)


## [the Drone's or key's screen Rect2, the Ring's screen centre, its screen radius, how far
## above the resting Drone the camera is (radians)] over [param station], with
## [param rail] the station's keys and [param portal] the portal view; the last is left out from
## a key; [] when the Gate is not on screen or the Ring has no place on it.
static func of(station: StationScene, rail: SendRail, portal: PortalView) -> Array:
	if station == null or not station.is_visible_in_tree():
		return []
	var centre: Vector2 = station.anchor(&"ring_inner")
	var radius: float = station.radius(&"ring_inner")
	if centre == Vector2.ZERO or radius <= 0.0:
		return []
	var to_screen: Transform2D = station.get_global_transform_with_canvas()
	var ring: Array = [to_screen * centre, radius * to_screen.get_scale().x]
	var hall: Station3D = station.get_3d()
	var pad: DroneStation3D = (
		hall.marker(&"DroneStation") as DroneStation3D if hall != null else null
	)
	if pad != null:
		var at: Vector3 = pad.get_drone().global_position
		return [to_screen * rect_in(hall, at)] + ring + [pitch_over(hall, at)]
	var from: Control = rail.get_key(&"drone")
	if portal.visible:
		from = portal.get_rail().get_key(&"drone")
	if from == null:
		return []
	return [from.get_global_rect()] + ring


## The rect on [param hall] that makes DroneLaunch draw its Drone over the one resting at
## [param at] (world), as big as it is there.
static func rect_in(hall: Station3D, at: Vector3) -> Rect2:
	var up: Vector3 = hall.get_camera().global_basis.y * DroneLaunch.FRAME_METRES
	var side: float = hall.project(at).distance_to(hall.project(at + up)) / DroneLaunch.BAY_SHARE
	return Rect2(hall.project(at) - Vector2(side, side) * 0.5, Vector2(side, side))


## How far above [param at] [param hall]'s camera is, in radians.
static func pitch_over(hall: Station3D, at: Vector3) -> float:
	var eye: Vector3 = hall.get_camera().global_position - at
	return atan2(eye.y, eye.z)
