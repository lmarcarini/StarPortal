class_name FloorActors
extends Control
## The Gate floor's live layer: plays a short cue for each event from [ActorCues]. Teams walk
## from the left door up the ramp into the horizon and come back down it; a crate lands at the
## ramp foot (the Drone's flight is no longer a floor cue: DroneLaunch shows it leaving its bay,
## 2026-12-13);
## intruders come out. The hall is lived in: staff on base stand at the console banks and a
## soldier at the blast door (nobody when the base has no one), someone walks across the floor
## every half minute or so, they step aside while a cue plays and take cover in an incursion.
## Presentation only: a cue that arrives while the station is not shown is skipped.
## Reduced motion (ambient movement off) turns cues into short fades.
## Bible: docs/content/interface-rethink.md section 2 (Show it happening)

const _STAGGER: float = 0.7
## Seconds between two reads of who is on base.
const _CREW_SECONDS: float = 2.0
## How far idle figures step aside while a cue plays, as a share of their bank's width.
const _ASIDE_SHARE: float = 0.3

var _station: StationScene = null
var _actors: Array[Actor] = []
var _idle: Array[Actor] = []
var _signals: Array[Signal] = []
var _calls: Array[Callable] = []
## The walker crossing the floor, or null; seconds until the next one; until the next crew read.
var _crosser: Actor = null
var _cross_in: float = ActorCues.CROSS_MIN_SECONDS
var _crew_in: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _floor_3d: FloorActors3D = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 4870


func _enter_tree() -> void:
	_signals = [
		EventBus.team_sent,
		EventBus.team_returned,
		EventBus.artefact_arrived,
		EventBus.incursion_breached,
	]
	_calls = [
		_on_team_sent,
		_on_team_returned,
		_on_simple.bind(&"artefact_arrived").unbind(1),
		_on_simple.bind(&"incursion_breached"),
	]
	for i: int in _signals.size():
		_signals[i].connect(_calls[i])


func _exit_tree() -> void:
	for i: int in _signals.size():
		_signals[i].disconnect(_calls[i])
	_signals.clear()
	_calls.clear()


## Plays over [param station]; on a 3D station the figures are drawn in its hall
## ([FloorActors3D]) and this layer draws nothing.
func bind(station: StationScene) -> void:
	_station = station
	_floor_3d = FloorActors3D.install(station, self)
	station.mode_changed.connect(_refit_3d)


func _refit_3d() -> void:
	_floor_3d = FloorActors3D.install(_station, self)
	queue_redraw()


## The 3D floor, or null on the plate.
func get_floor_3d() -> FloorActors3D:
	return _floor_3d


## True while a cue is playing (CLOSE then asks to be held).
func is_busy() -> bool:
	return not _actors.is_empty()


## The actors of the cues playing.
func get_actors() -> Array[Actor]:
	return _actors


## Starts [param cue] with [param count] figures (teams, intruders). Skipped while the
## station is not shown.
func play(cue: ActorCues.Cue, count: int = 1) -> void:
	if cue == ActorCues.Cue.NONE or not is_visible_in_tree():
		return
	var reduced: bool = not Settings.get_bool(&"display", &"ambient_movement")
	var figures: int = ActorCues.figures(cue, count)
	for i: int in maxi(1, figures):
		var actor: Actor = _actor_for(cue)
		actor.duration = ActorCues.duration(cue, reduced)
		actor.fade_only = reduced
		actor.delay = 0.0 if reduced else _STAGGER * i
		_actors.append(actor)


## Ends every cue at once.
func snap_all() -> void:
	for actor: Actor in _actors:
		actor.snap_to_end()
	_actors.clear()
	queue_redraw()


## Moves the cues on by [param delta] seconds.
func advance(delta: float) -> void:
	for actor: Actor in _actors:
		actor.advance(delta)
	for actor: Actor in _idle:
		actor.advance(delta)
	_ripple_for_gone()
	_actors = _actors.filter(func(a: Actor) -> bool: return not a.is_done())
	_crew_in -= delta
	if _crew_in <= 0.0:
		_crew_in = _CREW_SECONDS
		refresh_crew(_state())
	_advance_crosser(delta)
	queue_redraw()


# On the plate, ripples the horizon where a team's figure has just walked into it (in the 3D
# hall the people are TeamOnRamp's and Ring3D ripples for them).
func _ripple_for_gone() -> void:
	if _station == null or _floor_3d != null:
		return
	var horizon: HorizonLayer = _station.find_child("Horizon", true, false) as HorizonLayer
	for actor: Actor in _actors:
		if horizon != null and actor.route == Actor.Route.OUT and actor.is_done():
			horizon.ripple_at(position_of(actor))


## Reads who stands idle from [param state] (null: nobody).
func refresh_crew(state: GameState) -> void:
	var crew: Dictionary[StringName, int] = ActorCues.idle_crew(state)
	_idle.clear()
	for spot: StringName in crew:
		var person: Actor = Actor.new()
		person.route = Actor.Route.STAND
		person.figure = crew[spot]
		person.spot = spot
		_idle.append(person)


## The idle figures standing now.
func get_idle() -> Array[Actor]:
	return _idle


## The walker crossing the floor, or null.
func get_crosser() -> Actor:
	return _crosser


func _advance_crosser(delta: float) -> void:
	if _crosser != null:
		_crosser.advance(delta)
		if _crosser.is_done() or is_busy():
			_crosser = null
		return
	if not Settings.get_bool(&"display", &"ambient_movement"):
		return
	_cross_in -= delta
	if _cross_in > 0.0:
		return
	_cross_in = ActorCues.CROSS_MIN_SECONDS + _rng.randf() * ActorCues.CROSS_SPREAD_SECONDS
	var figure: int = ActorCues.crosser(_state(), _rng.randf())
	if figure < 0 or is_busy():
		return
	_crosser = Actor.new()
	_crosser.route = Actor.Route.CROSS
	_crosser.figure = figure
	_crosser.duration = ActorCues.CROSS_SECONDS


func _state() -> GameState:
	return SimClock.simulation.state if SimClock.simulation != null else null


func _process(delta: float) -> void:
	advance(delta)


func _actor_for(cue: ActorCues.Cue) -> Actor:
	var actor: Actor = Actor.new()
	match cue:
		ActorCues.Cue.TEAM_OUT:
			actor.route = Actor.Route.OUT
		ActorCues.Cue.TEAM_IN:
			actor.route = Actor.Route.IN
		ActorCues.Cue.INTRUDERS:
			actor.route = Actor.Route.RAMP_DOWN
			actor.figure = FigureSprite.Kind.INTRUDER
		_:
			actor.figure = -1
			actor.route = _route_for(cue)
			actor.prop = _prop_for(cue)
	return actor


## The route of a prop's [param cue]: the Drone crosses the hall (out from the left door, in
## back to it); a crate comes down the ramp; anything else goes up it.
static func _route_for(cue: ActorCues.Cue) -> Actor.Route:
	match cue:
		ActorCues.Cue.DRONE_OUT:
			return Actor.Route.OUT
		ActorCues.Cue.DRONE_IN:
			return Actor.Route.IN
		ActorCues.Cue.CRATE:
			return Actor.Route.RAMP_DOWN
	return Actor.Route.RAMP_UP


static func _prop_for(cue: ActorCues.Cue) -> Props.Kind:
	if cue == ActorCues.Cue.CRATE:
		return Props.Kind.CRATE
	return Props.Kind.DRONE


func _on_team_sent(_world: StringName, _objective: int, team: Array) -> void:
	play(ActorCues.Cue.TEAM_OUT, team.size())


func _on_team_returned(_world: StringName, _objective: int, _success: bool, team: Array) -> void:
	play(ActorCues.Cue.TEAM_IN, team.size())


func _on_simple(event_name: StringName) -> void:
	play(ActorCues.cue_of(event_name))


func _draw() -> void:
	if _station == null or _floor_3d != null:
		return
	for person: Actor in _idle:
		_draw_actor(person)
	if _crosser != null:
		_draw_actor(_crosser)
	for actor: Actor in _actors:
		if actor.has_started():
			_draw_actor(actor)


## Screen path of [param route] from the station's anchors.
func path_of(route: Actor.Route, spot: StringName = &"") -> PackedVector2Array:
	var ramp: PackedVector2Array = _station.shape(&"ramp")
	var door: Vector2 = _station.anchor(&"door_left")
	if ramp.size() < 2:
		return PackedVector2Array([door])
	match route:
		Actor.Route.OUT:
			return PackedVector2Array([door, ramp[1], ramp[0]])
		Actor.Route.IN:
			return PackedVector2Array([ramp[0], ramp[1], door])
		Actor.Route.RAMP_UP, Actor.Route.RAMP_DOWN:
			var up: bool = route == Actor.Route.RAMP_UP
			return PackedVector2Array([ramp[1], ramp[0]] if up else [ramp[0], ramp[1]])
		Actor.Route.CROSS:
			return _station.shape(&"crossing")
	return PackedVector2Array([_stand_at(spot, ramp[0].x)])


## Where an idle figure at [param spot] stands; aside from the ramp at [param ramp_x] while a
## cue plays.
func _stand_at(spot: StringName, ramp_x: float) -> Vector2:
	var bank: Rect2 = _station.rect_of(spot)
	var at: Vector2 = Vector2(bank.get_center().x, bank.end.y + 6.0)
	if is_busy():
		at.x += signf(at.x - ramp_x) * bank.size.x * _ASIDE_SHARE
	return at


## Where [param actor] is now on screen.
func position_of(actor: Actor) -> Vector2:
	var path: PackedVector2Array = path_of(actor.route, actor.spot)
	if actor.fade_only:
		return path[path.size() - 1]
	return ActorCues.along(path, actor.progress())


func _draw_actor(actor: Actor) -> void:
	var at: Vector2 = position_of(actor)
	var ramp: PackedVector2Array = _station.shape(&"ramp")
	var u: float = 1.0
	if ramp.size() >= 2 and ramp[1].y > ramp[0].y:
		u = clampf((at.y - ramp[0].y) / (ramp[1].y - ramp[0].y), 0.0, 1.0)
	var pose: ActorPose = ActorPose.new()
	pose.at = at
	pose.scale = _station.depth_at(&"ramp", u)
	pose.alpha = _alpha_of(actor, u)
	pose.phase = actor.elapsed
	if actor.figure < 0:
		Props.draw(self, actor.prop as Props.Kind, pose)
		return
	pose.rim = clampf(1.0 - u * 3.0, 0.0, 1.0) if _station_open() else 0.0
	FigureSprite.draw(self, actor.figure as FigureSprite.Kind, pose)


func _alpha_of(actor: Actor, u: float) -> float:
	var p: float = actor.progress()
	if actor.fade_only:
		return 1.0 - p
	if actor.route == Actor.Route.OUT and u < 0.08:
		return clampf(u / 0.08, 0.0, 1.0)
	if actor.route == Actor.Route.IN and p < 0.05:
		return p / 0.05
	return 1.0


func _station_open() -> bool:
	var ring: RingLayer = _station.find_child("RingLayer", true, false) as RingLayer
	return ring != null and ring.open_amount > 0.0
