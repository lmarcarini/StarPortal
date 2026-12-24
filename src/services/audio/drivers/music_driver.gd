class_name MusicAudioDriver
extends AudioDriver
## Driver of the music (docs/content/m17-sound.md section 7): the menu theme while the main menu
## is open, the game's music while a game is bound, silence in between (the opening film has its
## own score, and binds no game until it ends). The game's music waits [constant GAME_DELAY_S],
## so the menu theme or the film is gone before it starts. Pausing does not stop it.

## Seconds a track takes to fade out.
const FADE_OUT_S: float = 2.0
## Seconds from the start of a game to its music.
const GAME_DELAY_S: float = 3.0

var _menu_open: bool = false
var _in_game: bool = false
var _wait_s: float = 0.0
var _track: StringName = &""


## The track that should play now ([code]&""[/code] for silence), for tests.
func current_track() -> StringName:
	return _track


## The main menu opened or closed.
func set_menu_open(open: bool) -> void:
	_menu_open = open
	_refresh()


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
	_refresh()


func _update(delta: float) -> void:
	if _wait_s <= 0.0:
		return
	_wait_s -= delta
	_refresh()


func _wanted() -> StringName:
	if _in_game:
		return &"music_game" if _wait_s <= 0.0 else &""
	return &"music_menu" if _menu_open else &""


func _refresh() -> void:
	var wanted: StringName = _wanted()
	if wanted == _track:
		return
	if _track != &"":
		service.stop_loop(_track, FADE_OUT_S)
	_track = wanted
	if _track != &"":
		service.start_loop(_track, _track)
