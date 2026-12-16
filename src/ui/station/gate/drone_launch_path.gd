class_name DroneLaunchPath
extends RefCounted
## Where the Drone is seen flying when it launches (DroneScreen.launch_source,
## docs/content/location-record.md section 4, Step 3): from the portal console's drone bay (or
## the DRONE key, on the portal view's rail or the station's) into the open Ring, in screen
## space. Reads the controls only.
## Bible: docs/content/location-record.md section 4 (Step 3)


## [the bay's or key's screen Rect2, the Ring's screen centre, its screen radius] over
## [param station], with [param rail] the station's keys and [param portal] the portal view;
## [] when the Gate is not on screen or the Ring has no place on it.
static func of(station: StationScene, rail: SendRail, portal: PortalView) -> Array:
	if station == null or not station.is_visible_in_tree():
		return []
	var centre: Vector2 = station.anchor(&"ring_inner")
	var radius: float = station.radius(&"ring_inner")
	if centre == Vector2.ZERO or radius <= 0.0:
		return []
	var to_screen: Transform2D = station.get_global_transform_with_canvas()
	var from: Control = rail.get_key(&"drone")
	if portal.visible:
		from = portal.get_rail().get_key(&"drone")
		if portal.uses_desk():
			from = portal.get_desk_layer().get_console().drone
	if from == null:
		return []
	return [from.get_global_rect(), to_screen * centre, radius * to_screen.get_scale().x]
