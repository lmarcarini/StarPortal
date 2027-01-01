class_name AudioService
extends Node
## The sound service, registered as the [code]Audio[/code] autoload. It plays the sounds of
## the [SoundBank] on the buses of default_bus_layout.tres, follows the audio settings live,
## and owns one [AudioDriver] per sound group (drivers/<group>_driver.gd) that turn game events
## into [method play] calls. It reads the simulation ([code]SimClock.simulation[/code]) and
## the EventBus and never changes the game. While the pause menu freezes the scene tree, every
## sound stops where it is but the UI's and the music's ([constant AudioBuses.HEARD_IN_MENU]).
##
## From a driver: [code]service.play(&"ui_click")[/code] for a one-shot;
## [code]service.start_loop(&"gen_hum", &"generator_1")[/code] ... [code]stop_loop(key, 1.0)[/code]
## for a loop (the key is yours: one key, one loop); [method set_loop_volume] and
## [method set_loop_pitch] while it runs. An unknown id, or a bank entry whose files do not
## exist, warns once and does nothing.
## Design: docs/content/m17-sound.md sections 2 and 3.

## Emitted when the player switches view (a ViewSwitcher id), after the drivers were told.
signal view_changed(view_id: StringName)

## The view that is the Gate station; every other view low-passes the Gate bus.
const GATE_VIEW: StringName = &"gate_room"
## Loop key of the Drone in flight.
const DRONE_KEY: StringName = &"drone_flight"
## Longest [member debug_log] / [member debug_played] kept.
const DEBUG_LOG_MAX: int = 512

## The drivers created at start-up, in this order.
const _DRIVER_SCRIPTS: Array[GDScript] = [
	preload("res://src/services/audio/drivers/ui_driver.gd"),
	preload("res://src/services/audio/drivers/gate_driver.gd"),
	preload("res://src/services/audio/drivers/base_driver.gd"),
	preload("res://src/services/audio/drivers/comms_driver.gd"),
	preload("res://src/services/audio/drivers/alerts_driver.gd"),
	preload("res://src/services/audio/drivers/ambience_driver.gd"),
	preload("res://src/services/audio/drivers/music_driver.gd"),
]

## Every id asked of [method play] or [method start_loop], newest last (for tests; capped).
var debug_log: Array[StringName] = []
## Ids that really started a player (passed cooldown and had a file), newest last (capped).
var debug_played: Array[StringName] = []
## The bank in use; tests may add entries.
var bank: SoundBank = SoundBank.merged()
## When true (the autoload) the service binds drivers to [code]SimClock.simulation[/code] by
## itself each frame; tests set it false and call [method bind_simulation].
var follow_sim_clock: bool = true
## The drivers, one per group.
var drivers: Array[AudioDriver] = []

var _pool := AudioPlayerPool.new()
var _loops := AudioLoops.new()
var _time_s: float = 0.0
var _simulation: Simulation = null
var _view: StringName = &""
var _focused: bool = true
var _menu_muffle: bool = false
var _drone_flight: bool = false
var _linear: Dictionary[StringName, float] = {}
var _streams: Dictionary[StringName, Array] = {}
var _warned: Dictionary[StringName, bool] = {}
var _last_take: Dictionary[StringName, int] = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	process_mode = PROCESS_MODE_ALWAYS
	add_child(_pool)
	add_child(_loops)
	for script: GDScript in _DRIVER_SCRIPTS:
		var driver: AudioDriver = script.new()
		driver.service = self
		if not (driver is UiAudioDriver or driver is MusicAudioDriver):
			driver.process_mode = PROCESS_MODE_PAUSABLE
		drivers.append(driver)
		add_child(driver)
	_read_settings()
	if follow_sim_clock and Settings != null:
		Settings.setting_changed.connect(_on_setting_changed)


func _process(delta: float) -> void:
	if follow_sim_clock and SimClock.simulation != _simulation:
		bind_simulation(SimClock.simulation)
	advance(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_focused(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		set_focused(true)


## Plays one take of [param id] now (random take and pitch jitter). Does nothing for an id
## that is unknown, a loop, inside its cooldown, or without a file (those warn once).
## [param pitch] multiplies the pitch scale; [param take] 0..n-1 (wrapped) picks that take
## instead of a random one (a voice phrase chosen by its line). Returns the player now
## playing it, or null when nothing started (the player may be reused by a later sound).
func play(id: StringName, pitch: float = 1.0, take: int = -1) -> AudioStreamPlayer:
	_log(debug_log, id)
	var entry: SoundEntry = bank.get_entry(id)
	if entry == null or entry.loop:
		_warn_once(id, "Audio: no one-shot sound %s in the bank" % id)
		return null
	if not _pool.cooldown_ok(id, entry):
		return null
	var stream: AudioStream = _pick_stream(id, entry, take)
	if stream == null:
		return null
	var player: AudioStreamPlayer = _pool.play(id, entry, stream, _jitter(entry) * pitch)
	if player != null:
		_log(debug_played, id)
	return player


## Starts loop [param id] under [param key], fading in. The same id again under the same key
## does nothing; another id replaces the loop. Loops marked stops_on_pause start silent while
## the sim is paused.
func start_loop(id: StringName, key: StringName) -> void:
	_log(debug_log, id)
	var entry: SoundEntry = bank.get_entry(id)
	if entry == null or not entry.loop:
		_warn_once(id, "Audio: no loop sound %s in the bank" % id)
		return
	var stream: AudioStream = _pick_stream(id, entry)
	if stream != null and _loops.start(key, id, entry, stream):
		_log(debug_played, id)


## Fades loop [param key] out over [param fade_s] seconds and removes it (no-op if absent).
func stop_loop(key: StringName, fade_s: float = 0.5) -> void:
	_loops.stop(key, fade_s)


## Sets loop [param key]'s volume, linear 0..1 (1 is the entry's own level).
func set_loop_volume(key: StringName, linear: float) -> void:
	_loops.set_volume(key, linear)


## Sets loop [param key]'s pitch scale (1.0 is normal).
func set_loop_pitch(key: StringName, scale: float) -> void:
	_loops.set_pitch(key, scale)


## True while loop [param key] exists.
func is_loop_running(key: StringName) -> bool:
	return _loops.is_running(key)


## The loop manager, for inspecting players in tests.
func loops() -> AudioLoops:
	return _loops


## The one-shot pool, for inspecting players in tests.
func pool() -> AudioPlayerPool:
	return _pool


## The view the player is on (a ViewSwitcher id), or &"" before the first one.
func current_view() -> StringName:
	return _view


## Called when the player switches view: tells every driver, low-passes the Gate bus off the
## Gate station, then emits [signal view_changed].
func set_view(view_id: StringName) -> void:
	_view = view_id
	AudioBuses.set_effect(AudioBuses.GATE, AudioBuses.GATE_OFFSCREEN_EFFECT, view_id != GATE_VIEW)
	for driver: AudioDriver in drivers:
		driver.on_view(view_id)
	view_changed.emit(view_id)


## Muffles World, Gate, Voice and Ambience (low-pass about 800 Hz and -6 dB) while the pause
## menu is open; UI stays clear.
func set_menu_muffle(on: bool) -> void:
	_menu_muffle = on
	for bus: StringName in AudioBuses.MUFFLED:
		AudioBuses.set_effect(bus, AudioBuses.MUFFLE_EFFECT, on)
	_apply_volumes()


## The main menu opened or closed: its theme plays while it is open and no game is bound.
func set_menu_open(open: bool) -> void:
	for driver: AudioDriver in drivers:
		if driver is MusicAudioDriver:
			(driver as MusicAudioDriver).set_menu_open(open)


## Screen [param source] covers the game's music with [param id]: a track of the bank,
## [constant MusicAudioDriver.SILENCE], or [code]&""[/code] to give the music back.
func set_music_cover(source: Node, id: StringName) -> void:
	for driver: AudioDriver in drivers:
		if driver is MusicAudioDriver:
			(driver as MusicAudioDriver).set_cover(source.get_instance_id(), id)


## The Drone's camera is on screen: the Drone's flight is heard and the base is not (World, Gate
## and Ambience go silent; alerts and UI stay).
func set_drone_flight(on: bool) -> void:
	_drone_flight = on
	if on:
		start_loop(&"gate_drone_flight", DRONE_KEY)
	else:
		stop_loop(DRONE_KEY, 0.3)
	_apply_volumes()


## The Drone's signal broke off: its sound stops dead, and static takes over.
func cut_drone_flight() -> void:
	stop_loop(DRONE_KEY, 0.0)
	play(&"radio_static")


## Window focus changed; with audio/mute_unfocused on, Master is muted while unfocused.
func set_focused(focused: bool) -> void:
	_focused = focused
	_apply_volumes()


## Binds every driver to [param simulation] (the game started or was reloaded); null unbinds
## them (menu) and fades every loop out.
func bind_simulation(simulation: Simulation) -> void:
	if simulation == _simulation:
		return
	_simulation = simulation
	if simulation == null:
		_loops.stop_all(0.3)
		set_menu_muffle(false)
	for driver: AudioDriver in drivers:
		driver.bind(simulation)


## True while a simulation is bound.
func is_bound() -> bool:
	return _simulation != null


## Moves service time and loop fades by [param delta] seconds (the frame step; tests call it).
func advance(delta: float) -> void:
	_time_s += delta
	_pool.now_s = _time_s
	if not get_tree().paused:
		_loops.set_sim_paused(_simulation != null and _simulation.state.clock.is_paused)
	_loops.advance(delta)


## Sets the linear volume 0..1 of an audio setting ([code]master, music, effects, voice,
## ambience[/code]) on its bus; 0 mutes. Called by the Settings hook; tests may call it.
func apply_setting(key: StringName, linear: float) -> void:
	if not AudioBuses.VOLUME_BUSES.has(key):
		return
	_linear[key] = clampf(linear, 0.0, 1.0)
	_apply_volumes()


func _on_setting_changed(section: StringName, key: StringName, value: Variant) -> void:
	if section != &"audio":
		return
	if key == &"mute_unfocused":
		_apply_volumes()
	elif typeof(value) == TYPE_FLOAT:
		var linear: float = value
		apply_setting(key, linear)


func _read_settings() -> void:
	for key: StringName in AudioBuses.VOLUME_BUSES:
		_linear[key] = Settings.get_float(&"audio", key)
	_apply_volumes()


func _apply_volumes() -> void:
	for key: StringName in AudioBuses.VOLUME_BUSES:
		var bus: StringName = AudioBuses.VOLUME_BUSES[key]
		var extra: float = AudioBuses.MUFFLE_DB if _is_muffled(bus) else 0.0
		var linear: float = _linear.get(key, 1.0)
		if _drone_flight and bus == AudioBuses.AMBIENCE:
			linear = 0.0
		AudioBuses.set_volume(bus, linear, extra)
	for bus: StringName in [AudioBuses.WORLD, AudioBuses.GATE]:
		var open: float = 0.0 if _drone_flight else 1.0
		AudioBuses.set_volume(bus, open, AudioBuses.MUFFLE_DB if _menu_muffle else 0.0)
	var silent: bool = not _focused and _mute_unfocused()
	var master: float = _linear.get(&"master", 1.0)
	AudioBuses.set_muted(AudioBuses.MASTER, silent or master <= 0.0)


func _is_muffled(bus: StringName) -> bool:
	return _menu_muffle and AudioBuses.MUFFLED.has(bus)


func _mute_unfocused() -> bool:
	return Settings != null and Settings.get_bool(&"audio", &"mute_unfocused")


## A random take of [param id] (not the same as last time when there are several), loaded
## once; null, with one warning, when no take file exists.
func _pick_stream(id: StringName, entry: SoundEntry, take: int = -1) -> AudioStream:
	if not _streams.has(id):
		_streams[id] = _load_takes(id, entry)
	var streams: Array = _streams[id]
	if streams.is_empty():
		return null
	if take >= 0:
		return streams[take % streams.size()]
	var index: int = _rng.randi_range(0, streams.size() - 1)
	if streams.size() > 1 and index == _last_take.get(id, -1):
		index = (index + 1) % streams.size()
	_last_take[id] = index
	return streams[index]


func _load_takes(id: StringName, entry: SoundEntry) -> Array:
	var loaded: Array = []
	for path: String in entry.takes:
		if ResourceLoader.exists(path):
			loaded.append(load(path))
	if loaded.is_empty():
		_warn_once(id, "Audio: sound %s has no file (%s)" % [id, ", ".join(entry.takes)])
	if not AudioBuses.exists(entry.bus):
		_warn_once(id, "Audio: sound %s names an unknown bus %s" % [id, entry.bus])
		entry.bus = AudioBuses.EFFECTS
	return loaded


func _jitter(entry: SoundEntry) -> float:
	if entry.pitch_jitter <= 0.0:
		return 1.0
	return 1.0 + _rng.randf_range(-entry.pitch_jitter, entry.pitch_jitter)


func _warn_once(id: StringName, message: String) -> void:
	if _warned.has(id):
		return
	_warned[id] = true
	push_warning(message)


static func _log(entries: Array[StringName], id: StringName) -> void:
	entries.append(id)
	if entries.size() > DEBUG_LOG_MAX:
		entries.pop_front()
