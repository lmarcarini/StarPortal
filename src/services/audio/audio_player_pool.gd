class_name AudioPlayerPool
extends Node
## A fixed pool of AudioStreamPlayers for one-shots, with per-id voice limits and cooldowns.
## Owned by [AudioService], which keeps [member now_s] current.

## Players in the pool.
const SIZE: int = 24

## The service's clock in seconds; cooldowns are measured on it.
var now_s: float = 0.0

var _players: Array[AudioStreamPlayer] = []
## Id each player was last started for, parallel to [member _players].
var _ids: Array[StringName] = []
## Start time (service seconds) of each player's current play, parallel to [member _players].
var _started: Array[float] = []
var _last_play: Dictionary[StringName, float] = {}


func _ready() -> void:
	for index: int in SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
		_ids.append(&"")
		_started.append(-1.0)


## True if [param id] may start now: not inside its cooldown.
func cooldown_ok(id: StringName, entry: SoundEntry) -> bool:
	return entry.cooldown_s <= 0.0 or now_s - _last_play.get(id, -INF) >= entry.cooldown_s


## Plays [param stream] for [param id] with [param pitch]; applies the entry's bus, volume and
## max voices (the oldest play of the id is replaced). Returns the player, or null when the
## cooldown holds or every player is busy.
func play(
	id: StringName, entry: SoundEntry, stream: AudioStream, pitch: float
) -> AudioStreamPlayer:
	if not cooldown_ok(id, entry):
		return null
	var index: int = _slot_for(id, entry)
	if index < 0:
		return null
	var player: AudioStreamPlayer = _players[index]
	player.stream = stream
	player.bus = entry.bus
	# With the game frozen only the menu can ask for a sound (the Sound page's previews).
	var in_menu: bool = get_tree().paused
	player.process_mode = PROCESS_MODE_ALWAYS if in_menu else AudioBuses.player_mode(entry.bus)
	player.volume_db = entry.volume_db
	player.pitch_scale = pitch
	player.play()
	_ids[index] = id
	_started[index] = now_s
	_last_play[id] = now_s
	return player


## Number of players currently playing [param id].
func voices_playing(id: StringName) -> int:
	var count: int = 0
	for index: int in _players.size():
		if _ids[index] == id and _players[index].playing:
			count += 1
	return count


## The pool's players (for tests).
func players() -> Array[AudioStreamPlayer]:
	return _players


## Stops every play and forgets cooldowns.
func stop_all() -> void:
	for player: AudioStreamPlayer in _players:
		player.stop()
	_last_play.clear()


## Index of the player to use: a free one, or the oldest play of [param id] once it is at
## max voices; -1 when none can be used.
func _slot_for(id: StringName, entry: SoundEntry) -> int:
	if voices_playing(id) >= entry.max_voices:
		return _oldest_of(id)
	for index: int in _players.size():
		if not _players[index].playing:
			return index
	return -1


func _oldest_of(id: StringName) -> int:
	var best: int = -1
	for index: int in _players.size():
		if _ids[index] == id and _players[index].playing:
			if best < 0 or _started[index] < _started[best]:
				best = index
	return best
