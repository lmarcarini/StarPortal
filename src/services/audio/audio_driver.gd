class_name AudioDriver
extends Node
## Base of the seven per-group drivers (drivers/<group>_driver.gd), which turn what happens in
## the game into [code]service.play(id)[/code] calls. The [AudioService] creates every driver as
## its child, sets [member service], binds each to the running simulation when a game starts
## and unbinds it on the return to the menu. A driver reads the simulation, never writes it.
##
## Override these (all optional; do not override [code]_process[/code]):
## - [code]_ready()[/code]: runs once at start-up, with or without a game (so a UI driver can
##   hook the scene tree here). [member service] is already set.
## - [code]_on_bind()[/code]: a game started; [member simulation] is set. Connect to the
##   EventBus with [method listen] (connections are dropped for you on unbind).
## - [code]_update(delta)[/code]: every frame while bound. The first call after a bind has
##   [member just_bound] true: take your snapshot of the state and return without any sound, so
##   loading a game does not play a sound for everything that is already true.
## - [code]on_view(view_id)[/code]: the player switched to view [param view_id] (a
##   ViewSwitcher id such as &"gate_room"). Also called with no game bound.
## - [code]_on_unbind()[/code]: the game ended; clear your remembered snapshot.
## Design: docs/content/m17-sound.md section 3.

## The service to play through (play, start_loop, stop_loop, set_loop_volume, ...).
var service: AudioService = null
## The running simulation, or null in the main menu. Read only: [code]simulation.state[/code].
var simulation: Simulation = null
## True from [method bind] until the first [code]_update[/code] call has finished.
var just_bound: bool = false

var _listens: Array[Array] = []


func _init() -> void:
	set_process(false)


func _process(delta: float) -> void:
	if simulation == null:
		return
	_update(delta)
	just_bound = false


## True while a simulation is bound.
func is_bound() -> bool:
	return simulation != null


## The game state of the bound simulation, or null when unbound.
func state() -> GameState:
	return simulation.state if simulation != null else null


## True while simulated time is stopped (paused or held); false when unbound.
func is_sim_paused() -> bool:
	return simulation != null and simulation.state.clock.is_paused


## The view the player is on now (a ViewSwitcher id), or &"" before any view was shown.
func current_view() -> StringName:
	return service.current_view() if service != null else &""


## Connects [param callable] to [param event] (usually an EventBus signal) until unbind.
func listen(event: Signal, callable: Callable) -> void:
	if event.is_connected(callable):
		return
	event.connect(callable)
	_listens.append([event, callable])


## Called by the service when a game starts. Sets [member simulation] and [member just_bound],
## then runs [code]_on_bind[/code].
func bind(new_simulation: Simulation) -> void:
	unbind()
	if new_simulation == null:
		return
	simulation = new_simulation
	just_bound = true
	set_process(true)
	_on_bind()


## Called by the service on the return to the menu: runs [code]_on_unbind[/code], drops every
## [method listen] connection and clears [member simulation]. Safe to call when unbound.
func unbind() -> void:
	if simulation == null:
		return
	_on_unbind()
	for pair: Array in _listens:
		var event: Signal = pair[0]
		var callable: Callable = pair[1]
		if event.is_connected(callable):
			event.disconnect(callable)
	_listens.clear()
	simulation = null
	just_bound = false
	set_process(false)


## Virtual: the player switched to [param view_id]. Default does nothing.
func on_view(_view_id: StringName) -> void:
	pass


## Virtual: a game started. Default does nothing.
func _on_bind() -> void:
	pass


## Virtual: the game ended. Default does nothing.
func _on_unbind() -> void:
	pass


## Virtual: every frame while bound; see [member just_bound]. Default does nothing.
func _update(_delta: float) -> void:
	pass
