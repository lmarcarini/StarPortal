class_name MusicAudioDriver
extends AudioDriver
## Driver of the music (docs/content/m17-sound.md section 7): the menu theme while the main menu
## is open, the game's music while a game is bound, silence in between (the opening film has its
## own score, and binds no game until it ends). The game's music waits [constant GAME_DELAY_S],
## so the menu theme or the film is gone before it starts. Pausing does not stop it.
##
## The game's music is two recordings of the same bars playing together: toned down while no
## generator runs, full while one does. The change waits for the next bar line. A screen may
## cover the music with a piece of its own or with silence ([method set_cover]); the game's
## music runs on unheard and comes back when the screen closes.

## Cover for a screen without music.
const SILENCE: StringName = &"silence"
## Seconds a track takes to fade out.
const FADE_OUT_S: float = 2.0
## Seconds from the start of a game to its music.
const GAME_DELAY_S: float = 3.0
## Seconds the game's music takes to go under a cover and to come back.
const COVER_FADE_S: float = 1.2
## Length of a bar of the game's music (100 beats a minute, four to a bar).
const BAR_S: float = 2.4
## Seconds before the bar line that the change of version starts, to be there on the beat.
const BAR_LEAD_S: float = 0.08
## Seconds the change takes: up at once, down over half a bar.
const POWER_UP_S: float = 0.12
const POWER_DOWN_S: float = 1.2
## Places of the two versions in the game's track (audio/music/game_theme.tres).
const QUIET_LAYER: int = 0
const FULL_LAYER: int = 1

const _GAME: StringName = &"music_game"
const _SILENT_LAYER_DB: float = -60.0

var _menu_open: bool = false
var _in_game: bool = false
var _wait_s: float = 0.0
var _track: StringName = &""
var _covers: Dictionary[int, StringName] = {}
var _cover: StringName = &""
var _heard: float = 1.0
var _full: bool = false
var _mix: float = 0.0
var _position_s: float = 0.0


## The track that should play now ([code]&""[/code] for silence), for tests. Under a cover it is
## still the game's music, playing unheard.
func current_track() -> StringName:
	return _track


## What covers the game's music: a track, [constant SILENCE], or [code]&""[/code].
func current_cover() -> StringName:
	return _cover


## True once the full version was chosen (from the bar line on), false for the toned-down one.
func is_full() -> bool:
	return _full


## The main menu opened or closed.
func set_menu_open(open: bool) -> void:
	_menu_open = open
	_refresh()


## Screen [param source] (its instance id) covers the music with track [param id] or with
## [constant SILENCE]; [code]&""[/code] takes its cover away. Silence wins over a track.
func set_cover(source: int, id: StringName) -> void:
	if id == &"":
		_covers.erase(source)
	else:
		_covers[source] = id
	_refresh_cover()


## True when a bar line, less the lead, lies between two positions in the track.
static func crosses_bar(from_s: float, to_s: float) -> bool:
	return floori((from_s + BAR_LEAD_S) / BAR_S) != floori((to_s + BAR_LEAD_S) / BAR_S)


## True while any generator of [param game] runs.
static func has_power(game: GameState) -> bool:
	for room: RoomState in game.base.rooms:
		var def: RoomDef = game.room_defs.get(room.def_id)
		if def == null or def.power_output_mw <= 0.0 or not PowerRules.is_standing(room):
			continue
		if PowerRules.is_running(room, def):
			return true
	return false


func _on_bind() -> void:
	_in_game = true
	_wait_s = GAME_DELAY_S
	_refresh()


## The service has faded every loop out by now, unless another game takes over at once: then the
## music plays on under it.
func _on_unbind() -> void:
	_in_game = false
	_wait_s = 0.0
	_track = &""
	if _cover != &"" and _cover != SILENCE:
		service.stop_loop(_cover, COVER_FADE_S)
	_cover = &""
	_refresh()


func _update(delta: float) -> void:
	if _wait_s > 0.0:
		_wait_s -= delta
		_refresh()
	_refresh_cover()
	if _track != _GAME:
		return
	_heard = move_toward(_heard, 1.0 if _cover == &"" else 0.0, delta / COVER_FADE_S)
	service.set_loop_volume(_GAME, _heard)
	_follow_power(delta)


func _wanted() -> StringName:
	if _in_game:
		return _GAME if _wait_s <= 0.0 else &""
	return &"music_menu" if _menu_open else &""


func _refresh() -> void:
	var wanted: StringName = _wanted()
	if wanted == _track:
		return
	if _track != &"":
		service.stop_loop(_track, FADE_OUT_S)
	_track = wanted
	if _track == &"":
		return
	var goes_on: bool = service.is_loop_running(_track)
	service.start_loop(_track, _track)
	if _track == _GAME and not goes_on:
		_start_version()


func _refresh_cover() -> void:
	var wanted: StringName = &""
	if _in_game and not _covers.is_empty():
		wanted = SILENCE if _covers.values().has(SILENCE) else _covers.values()[0]
	if wanted == _cover:
		return
	if _cover != &"" and _cover != SILENCE:
		service.stop_loop(_cover, COVER_FADE_S)
	_cover = wanted
	if _cover != &"" and _cover != SILENCE:
		service.start_loop(_cover, _cover)


## A new start of the game's music opens in the version the base calls for.
func _start_version() -> void:
	_heard = 1.0 if _cover == &"" else 0.0
	_full = has_power(state())
	_mix = 1.0 if _full else 0.0
	_position_s = 0.0
	_apply_mix()


func _follow_power(delta: float) -> void:
	var player: AudioStreamPlayer = service.loops().player_of(_GAME)
	if player == null:
		return
	var now_s: float = player.get_playback_position()
	if crosses_bar(_position_s, now_s):
		_full = has_power(state())
	_position_s = now_s
	var target: float = 1.0 if _full else 0.0
	if _mix == target:
		return
	_mix = move_toward(_mix, target, delta / (POWER_UP_S if _full else POWER_DOWN_S))
	_apply_mix()


func _apply_mix() -> void:
	var player: AudioStreamPlayer = service.loops().player_of(_GAME)
	var layers: AudioStreamSynchronized = (
		player.stream as AudioStreamSynchronized if player else null
	)
	if layers == null:
		return
	layers.set_sync_stream_volume(QUIET_LAYER, _layer_db(1.0 - _mix))
	layers.set_sync_stream_volume(FULL_LAYER, _layer_db(_mix))


static func _layer_db(linear: float) -> float:
	return maxf(AudioBuses.linear_to_bus_db(linear), _SILENT_LAYER_DB)
