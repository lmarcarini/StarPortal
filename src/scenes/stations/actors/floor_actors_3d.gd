class_name FloorActors3D
extends Node3D
## The Gate floor's people and props in 3D (M5-04): mirrors [FloorActors] (which keeps the
## cues, timing and who stands idle) with 3D figures and props on fixed paths built from the
## hall's markers: props up or down the ramp and intruders out of the horizon. Staff are never
## drawn here any more: they are TeamOnRamp's sprites of real people (the staff mannequins went
## in the 2026-12-09 playtest). Nor are artefacts: they come on hover pallets, which this adds to
## the hall ([HallArtefacts]). The intruders are 3D Ossar ([OssarIntruder]).
## Bible: docs/content/interface-reference.md section 7

## Metres between two intruders who stand side by side.
const APART: float = 1.1

var _floor: FloorActors = null
var _view: Station3D = null
## The intruders in the hall, by the actor that sent them.
var _sent: Dictionary[Actor, OssarIntruder] = {}
var _props: Dictionary[int, MeshInstance3D] = {}


## Follows [param floor] in [param view]'s hall.
func bind(floor: FloorActors, view: Station3D) -> void:
	_floor = floor
	_view = view


## Figures shown now.
func shown_figures() -> int:
	return _sent.size()


## The intruders in the hall now.
func get_intruders() -> Array[OssarIntruder]:
	return _sent.values()


## The props shown now, by Props.Kind.
func shown_props() -> Array[int]:
	var out: Array[int] = []
	for kind: int in _props:
		if _props[kind].visible:
			out.append(kind)
	return out


func _process(delta: float) -> void:
	refresh()
	advance(delta)


## Places every prop and intruder for the floor's actors now. No staff mannequin is drawn
## (owner playtest 2026-12-09): the staff in the hall are TeamOnRamp's sprites of real people.
func refresh() -> void:
	if _floor == null:
		return
	var props: Array[Actor] = []
	var intruders: Array[Actor] = []
	for actor: Actor in _floor.get_actors():
		if not actor.has_started():
			continue
		if actor.figure < 0:
			if actor.prop != Props.Kind.CRATE:
				props.append(actor)
		elif actor.figure == FigureSprite.Kind.INTRUDER:
			intruders.append(actor)
	_send_intruders(intruders)
	_place_props(props)


## Sends a new Ossar on their way for each intruder of [param actors] whose turn has come. They
## walk on to the blast door after the cue has ended, so the Ring's controls do not wait for them.
func _send_intruders(actors: Array[Actor]) -> void:
	for actor: Actor in actors:
		if _sent.has(actor):
			continue
		var path: PackedVector3Array = FloorPaths3D.path_of(_view, Actor.Route.IN, &"")
		var intruder: OssarIntruder = OssarIntruder.on_way(_sent.size(), path)
		_sent[actor] = intruder
		add_child(intruder)


## Moves the intruders on by [param delta] seconds and takes away those who have left. With
## reduced motion they only stand side by side below the ramp while the cue lasts.
func advance(delta: float) -> void:
	for actor: Actor in _sent.keys():
		var intruder: OssarIntruder = _sent[actor]
		if actor.fade_only:
			var foot: Vector3 = FloorPaths3D.path_of(_view, Actor.Route.RAMP_DOWN, &"")[2]
			intruder.stand(foot + Vector3((_sent.values().find(intruder) - 1) * APART, 0.0, 1.0))
		else:
			intruder.advance(delta)
		if actor.is_done() and (actor.fade_only or intruder.is_gone()):
			_sent.erase(actor)
			intruder.queue_free()


func _place_props(props: Array[Actor]) -> void:
	for mesh: MeshInstance3D in _props.values():
		mesh.visible = false
	for actor: Actor in props:
		if not _props.has(actor.prop):
			_props[actor.prop] = FloorPaths3D.prop_mesh(actor.prop)
			add_child(_props[actor.prop])
		var mesh: MeshInstance3D = _props[actor.prop]
		mesh.visible = _alpha(actor) > 0.5
		_put(mesh, actor)


func _put(node: Node3D, actor: Actor) -> void:
	var path: PackedVector3Array = FloorPaths3D.path_of(_view, actor.route, actor.spot)
	var t: float = 1.0 if actor.fade_only else actor.progress()
	var at: Vector3 = FloorPaths3D.along(path, t)
	var ahead: Vector3 = FloorPaths3D.along(path, minf(1.0, t + 0.02))
	if actor.route == Actor.Route.STAND and _floor.is_busy():
		at.x += signf(at.x) * 1.2
	node.position = at
	var dir: Vector3 = ahead - at
	dir.y = 0.0
	if dir.length() > 0.001:
		node.rotation.y = atan2(dir.x, dir.z)
	elif actor.route == Actor.Route.STAND:
		node.rotation.y = 0.0


func _alpha(actor: Actor) -> float:
	if actor.fade_only:
		return 1.0 - actor.progress()
	return 1.0


## Adds the 3D floor to [param station]'s hall for [param floor]; null when not 3D.
static func install(station: StationScene, floor: FloorActors) -> FloorActors3D:
	var view: Station3D = station.get_3d()
	if view == null or view.get_root() == null:
		return null
	var actors: FloorActors3D = FloorActors3D.new()
	actors.name = "FloorActors3D"
	view.get_root().add_child(actors)
	actors.bind(floor, view)
	HallArtefacts.install(station, view)
	return actors
