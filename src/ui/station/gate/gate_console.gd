class_name GateConsole
extends Control
## The Gate station's controls on the Ring overlay (interface-reference.md section 5): the main
## key on the Ring's top clamp (DIAL, CLOSE while open, ANSWER while an incoming wormhole waits)
## with where it leads written on it, an IGNORE disc beside it while someone is coming, and the
## Shutter's disc, there only once the Shutter is installed and lit while it is down.
## It submits DialCommand, CloseWormholeCommand, AnswerIncomingCommand,
## IgnoreIncomingCommand and SetShutterCommand; a refusal shows as the key's hover reason and
## a shake, never as text.
## Bible: docs/content/interface-rethink.md section 4 (Gate, Console)

## A DialCommand for [param address] was accepted (the alien panel shows the dial).
signal dialled(address: GateAddress)
## The Ring has not the power to dial [param address] (HorizonFailure's [param reason]): it is
## dialled for show, nothing was submitted.
signal underpowered(address: GateAddress, reason: HorizonFailure.Kind)
## The address DIAL would dial changed (null for none).
signal target_changed(address: GateAddress)

## The main key's text for each MainKeyRules.Mode.
const _KEY_TEXT: Array[String] = ["HW_KEY_DIAL", "HW_KEY_CLOSE", "HW_KEY_ANSWER", "HW_KEY_DIAL"]

var _simulation: Simulation = null
var _destination: GateDestination = null
var _refusal: StringName = &""
var _close_busy: Callable = Callable()
var _shake: Tween = null
var _composing: bool = false

@onready var _key: DialKey = %MainKey
@onready var _shutter: IconKey = %ShutterKey
@onready var _ignore: IconKey = %IgnoreKey


func _ready() -> void:
	_key.activated.connect(press_main_key)
	_key.set_meta(&"ui_sound", &"select")
	_key.label_size = 38
	_shutter.icon_id = &"shutter"
	_shutter.look = IconKey.Look.DISC
	_shutter.set_help("STATION_HELP_SHUTTER")
	_shutter.pressed.connect(toggle_shutter)
	_ignore.icon_id = &"cross"
	_ignore.look = IconKey.Look.DISC
	_ignore.visible = false
	_ignore.set_help("GATE_INCOMING_IGNORE")
	_ignore.pressed.connect(ignore_incoming)
	resized.connect(_layout)
	_layout()
	set_process(false)


## Reads [param simulation] from now on.
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_refusal = &""
	set_process(true)
	refresh()


## Extra check that makes CLOSE ask to be held (the floor actors' cue in progress).
func set_close_busy_check(check: Callable) -> void:
	_close_busy = check


## Makes [param destination] the one DIAL dials (null clears).
func select_destination(destination: GateDestination) -> void:
	_destination = destination
	_composing = false
	_refusal = &""
	refresh()
	target_changed.emit(destination.address if destination != null else null)


## Makes [param address] (being composed) the one to dial; the key then says NEW ADDRESS.
func select_composing(address: GateAddress) -> void:
	_destination = GateDestination.of(address, "")
	_composing = true
	_refusal = &""
	refresh()
	target_changed.emit(address)


## The address composed was changed to [param address] (null while incomplete): DIAL follows it
## when what it would dial is the composed one, never a destination card's.
func update_composing(address: GateAddress) -> void:
	if not _composing:
		return
	var before: GateAddress = _destination.address if _destination != null else null
	if address != null and before != null and before.equals(address):
		return
	_destination = GateDestination.of(address, "") if address != null else null
	_refusal = &""
	refresh()
	target_changed.emit(address)


## The destination selected, or null.
func get_destination() -> GateDestination:
	return _destination


## Presses the main key only when it would dial the selected address (a location record's
## Dial); while the Ring is busy nothing happens and the key shows why.
func dial_if_ready() -> void:
	if _simulation == null:
		return
	var address: GateAddress = _destination.address if _destination != null else null
	if MainKeyRules.mode_of(_simulation.state, address) == MainKeyRules.Mode.DIAL:
		press_main_key()


## Presses the main key: dials, or closes the wormhole.
func press_main_key() -> void:
	if _simulation == null:
		return
	var state: GameState = _simulation.state
	var address: GateAddress = _destination.address if _destination != null else null
	match MainKeyRules.mode_of(state, address):
		MainKeyRules.Mode.CLOSE:
			_simulation.submit(CloseWormholeCommand.new())
		MainKeyRules.Mode.ANSWER:
			_simulation.submit(AnswerIncomingCommand.new())
		MainKeyRules.Mode.DIAL:
			var result: CommandResult = _simulation.submit(DialCommand.create(address))
			if not result.is_ok:
				_refuse_dial(address, result.error_code)
			else:
				dialled.emit(address)
		MainKeyRules.Mode.OFF:
			var reason: StringName = MainKeyRules.reason_of(state, address)
			_refuse(reason)
			if reason == &"GATE_DIAL_CAPACITORS_EMPTY":
				underpowered.emit(address, HorizonFailure.Kind.NO_CHARGE)
	refresh()


## Lets the incoming wormhole ring out (IgnoreIncomingCommand).
func ignore_incoming() -> void:
	if _simulation != null:
		_simulation.submit(IgnoreIncomingCommand.new())


## The IGNORE key, shown while an incoming wormhole waits.
func get_ignore_key() -> IconKey:
	return _ignore


## The hover reason shown on the key now (a refusal or why it is off); "" for none.
func get_key_reason() -> String:
	var card: HoverCard = _key.find_child("HoverCard", false, false) as HoverCard
	return card.get_text() if card != null else ""


## The main key.
func get_main_key() -> BigKey:
	return _key


## The Shutter's disc.
func get_shutter_key() -> IconKey:
	return _shutter


func _process(_delta: float) -> void:
	refresh()


## Redraws every key for the state now.
func refresh() -> void:
	if _simulation == null or not is_node_ready():
		return
	var state: GameState = _simulation.state
	var address: GateAddress = _destination.address if _destination != null else null
	var mode: MainKeyRules.Mode = MainKeyRules.mode_of(state, address)
	var closes: bool = mode == MainKeyRules.Mode.CLOSE
	_key.text = _KEY_TEXT[mode]
	_key.is_ready = mode != MainKeyRules.Mode.OFF
	_key.key_style = BigKey.KeyStyle.HAZARD if closes else BigKey.KeyStyle.AMBER
	var words: String = leads_to(mode)
	if words != _key.caption:
		_key.caption = words
	_ignore.visible = mode == MainKeyRules.Mode.ANSWER
	var busy: bool = MainKeyRules.close_needs_confirm(state)
	if _close_busy.is_valid():
		var extra: bool = _close_busy.call()
		busy = busy or extra
	_key.hold_to_confirm = closes and busy
	var reason: StringName = MainKeyRules.reason_of(state, address)
	if closes or mode == MainKeyRules.Mode.ANSWER:
		reason = &""
	_set_key_reason(_refusal if _refusal != &"" else reason)
	_shutter.visible = ShutterRules.is_installed(state)
	var down: bool = ShutterRules.is_closed(state)
	_shutter.set_state(IconKey.KeyState.ACTIVE if down else IconKey.KeyState.READY)


## Where the main key leads in [param mode]: the open wormhole's world, the destination's name,
## NEW ADDRESS for one never reached, "" for none.
func leads_to(mode: MainKeyRules.Mode) -> String:
	var state: GameState = _simulation.state
	if mode == MainKeyRules.Mode.CLOSE:
		var world: StringName = state.gate.connected_world_id
		return "" if world.is_empty() else LocationName.of(world, state)
	if _destination == null or mode == MainKeyRules.Mode.ANSWER:
		return ""
	if _composing or _destination.title.is_empty():
		return tr(&"STATION_NEW_ADDRESS").capitalize()
	# Read now: the player may have named the world since it was chosen.
	if not _destination.world_id.is_empty():
		return LocationName.of(_destination.world_id, state)
	return _destination.title


## Lowers or raises the Shutter.
func toggle_shutter() -> void:
	if _simulation == null:
		return
	_simulation.submit(SetShutterCommand.create(not ShutterRules.is_closed(_simulation.state)))
	refresh()


func _layout() -> void:
	GateLayout.put(_key, &"ring_gate_dial", size.x)
	GateLayout.put(_shutter, &"ring_gate_shutter", size.x)
	GateLayout.put(_ignore, &"ring_gate_ignore", size.x)


func _set_key_reason(key: StringName) -> void:
	var card: HoverCard = _key.find_child("HoverCard", false, false) as HoverCard
	var help: String = String(key) if key != &"" else "STATION_HELP_MAIN_KEY"
	if card == null:
		card = HoverCard.attach(_key, help)
	card.set_text(help)
	card.is_quiet = key.is_empty()


func _refuse_dial(address: GateAddress, code: StringName) -> void:
	_refuse(MainKeyRules.refusal_key(code))
	var reason: HorizonFailure.Kind = HorizonFailure.of_refusal(code)
	if reason != HorizonFailure.Kind.NONE:
		underpowered.emit(address, reason)


func _refuse(key: StringName) -> void:
	_refusal = key
	_set_key_reason(key)
	if _shake != null:
		_shake.kill()
	var start: float = GateLayout.region(&"ring_gate_dial", size.x).position.x
	_shake = create_tween()
	for dx: float in [6.0, -6.0, 4.0, -4.0, 0.0]:
		_shake.tween_property(_key, "position:x", start + dx, 0.04)
