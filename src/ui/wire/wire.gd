class_name Wire
extends Control
## The wire (interface-reference.md section 4; interface-rethink.md section 6), top left, 368 px
## wide. Cards (96 high, 10 px apart) are only for what needs the player, the most pressing
## first ([WireDigest]); [constant VISIBLE] show and a +N key opens the others, up to
## [constant OPEN_VISIBLE]. With none waiting that key opens the full log.
## Everything that only informs shares one slim news line ([WireNews]) under them, which leaves
## after [constant INFO_SECONDS] of real time; the time starts again when more news comes in and
## stops while the game is paused or the mouse is on the line (owner, 2026-12-16 and
## 2026-12-23). News from before a load is not repeated.
## Every card can be dismissed: an event card for the session, a condition card while its cause
## holds (it comes back once the cause has cleared and returns); condition cards also go when
## their cause does. The wire never pauses the game. A key's command is submitted here (the UI
## builds commands, never mutates); screens and the shell's own steps (rescue, report) go out as
## signals.
## Bible: docs/content/interface-rethink.md sections 3 and 6

## Asks to show [param view_id] on [param sub_tab].
signal open_view(view_id: StringName, sub_tab: StringName)
## Asks the shell to run [param step] (&"rescue", &"report") for [param card].
signal step_requested(step: StringName, card: WireCardData)
## The stack key was pressed with no card waiting: open the full log.
signal log_requested
## A GO TO key of an alert's card: the shell opens its screen and selects its target.
signal entry_chosen(entry: AlertEntry)

## Screens that cover the station whole (the alien panel, the MOTH screen, the team report)
## join this group; the wire hides while one is shown.
const COVER_GROUP: StringName = &"covers_frame"
## Width of the wire's column, in pixels.
const WIDTH: float = 368.0
## Gap between two cards, in pixels.
const GAP: float = 10.0
## Size of the +N key.
const STACK_SIZE: Vector2 = Vector2(120, 44)
## Cards shown; the rest wait behind the +N key.
const VISIBLE: int = 3
## Cards shown once the +N key is pressed.
const OPEN_VISIBLE: int = 5
## Seconds the news line stays on the wire.
const INFO_SECONDS: float = 6.0

## The alerts the wire reads (the old alert list, now a model only).
var alerts: AlertList = null

var _simulation: Simulation = null
var _cards: Array[WireCardData] = []
var _shown: Dictionary[String, bool] = {}
var _signature: String = ""
var _dismissed: Dictionary[String, bool] = {}
var _news: Array[WireCardData] = []
var _news_left: float = 0.0
## True while the +N key has opened the waiting cards.
var _is_open: bool = false
var _news_line: WireNews = WireNews.new()
var _stack: RefKey = RefKey.new()
var _column: Control = Control.new()
## True on the Ring overlay: the cards are bronze discs ([WireDisc]).
var _on_ring: bool = false


func _init() -> void:
	name = &"Wire"
	size = Vector2(WIDTH, (WireCard.SIZE.y + GAP) * OPEN_VISIBLE + STACK_SIZE.y)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_column)
	_stack.name = "WireStack"
	_stack.size = STACK_SIZE
	_stack.label_size = 20
	_stack.visible = false
	_stack.pressed.connect(_on_stack_pressed)
	add_child(_stack)
	_news_line.action_pressed.connect(_on_news_pressed)
	add_child(_news_line)


func _ready() -> void:
	_stack.set_help("WIRE_STACK")


func _enter_tree() -> void:
	for signal_name: StringName in _signals():
		EventBus.connect(signal_name, _on_event)


func _exit_tree() -> void:
	for signal_name: StringName in _signals():
		EventBus.disconnect(signal_name, _on_event)


func _process(_delta: float) -> void:
	visible = not CoverShield.covered(get_tree())
	if visible:
		run_timers(_delta)


## Runs the news line's time by [param seconds] (stopped while paused or hovered) and clears it
## when the time is up.
func run_timers(seconds: float) -> void:
	if _simulation == null or _simulation.state.clock.is_paused or _news.is_empty():
		return
	if _news_line.get_global_rect().has_point(get_global_mouse_position()):
		return
	_news_left -= seconds
	_news_line.set_drain(maxf(0.0, _news_left) / INFO_SECONDS)
	if _news_left <= 0.0:
		_dismiss(_news)


## Seconds left before [param data] leaves the news line; -1 when it is not on it.
func seconds_left(data: WireCardData) -> float:
	for item: WireCardData in _news:
		if item.key() == data.key():
			return _news_left
	return -1.0


## Reads [param simulation] and [param model] (after a start or a load). News already there is
## old: it is not shown.
func bind(simulation: Simulation, model: AlertList) -> void:
	_simulation = simulation
	if alerts != model:
		alerts = model
		alerts.changed.connect(refresh)
	_shown.clear()
	_is_open = false
	for old: WireCardData in WireDigest.of(_all_cards()).news:
		_dismissed[old.key()] = true
	refresh()


## Rebuilds the cards and the news line from the state; new cards slide in.
func refresh() -> void:
	if _simulation == null or alerts == null:
		return
	var state: GameState = _simulation.state
	var all: Array[WireCardData] = _all_cards()
	_forget_cleared(all)
	var digest: WireDigest = WireDigest.of(all.filter(_is_undismissed))
	for item: WireCardData in digest.read:
		_dismissed[item.key()] = true
	_cards = digest.cards
	if _on_ring:
		_cards = _cards.filter(func(c: WireCardData) -> bool: return c.kind != &"phone_call")
	_is_open = _is_open and _cards.size() > VISIBLE
	_take_news(digest.news)
	var signature: String = _signature_of(state)
	if signature == _signature:
		return
	_signature = signature
	_rebuild(state)


## Shows the cards as bronze discs ([param on]: the Ring overlay, where a phone call has its own
## key) or as plates.
func set_on_ring(on: bool) -> void:
	_on_ring = on
	_news_line.set_on_ring(on)
	_stack.skin = RefKey.Finish.DISC if on else RefKey.Finish.PLATE
	_signature = ""
	refresh()


## The cards on the wire now, most pressing first (shown and waiting).
func get_cards() -> Array[WireCardData]:
	return _cards.duplicate()


## The news on the news line, newest first.
func get_news() -> Array[WireCardData]:
	return _news.duplicate()


## The news line.
func get_news_line() -> WireNews:
	return _news_line


## The card nodes shown, top first.
func get_card_nodes() -> Array[WireCard]:
	var found: Array[WireCard] = []
	for child: Node in _column.get_children():
		if child is WireCard and not child.is_queued_for_deletion():
			found.append(child as WireCard)
	return found


## The +N key (its label counts the waiting cards).
func get_stack() -> RefKey:
	return _stack


## The first shown card of [param kind], or null.
func card_of(kind: StringName) -> WireCard:
	for card: WireCard in get_card_nodes():
		if card.get_data().kind == kind:
			return card
	return null


## Every action key shown, top card first (the focus ring).
func get_keys() -> Array[Button]:
	var found: Array[Button] = []
	for card: WireCard in get_card_nodes():
		found.append_array(card.get_keys())
	if _stack.visible:
		found.append(_stack)
	if not _news.is_empty():
		found.append_array(_news_line.get_keys())
	return found


## Runs [param action] of [param card]: submits its command, opens its screen, dismisses the
## card or asks the shell for its step.
func press(card: WireCardData, action: WireAction) -> void:
	if action.special == &"dismiss":
		_dismiss([card])
		return
	if action.command != null:
		_simulation.submit(action.command)
		_signature = ""
		refresh()
		return
	if not action.special.is_empty():
		step_requested.emit(action.special, card)
		if action.special == &"report":
			_dismiss([card])
		return
	if card.entry != null and action.id == &"go_to":
		entry_chosen.emit(card.entry)
		return
	open_view.emit(action.view_id, action.sub_tab)


func _all_cards() -> Array[WireCardData]:
	return WireRules.cards(_simulation.state, alerts.entries())


func _is_undismissed(card: WireCardData) -> bool:
	return not _dismissed.has(card.key())


## Hides [param gone] and every card they stand for.
func _dismiss(gone: Array[WireCardData]) -> void:
	for card: WireCardData in gone.duplicate():
		_dismissed[card.key()] = true
		for member: WireCardData in card.group:
			_dismissed[member.key()] = true
	refresh()


## Puts [param news] on the news line, with its full time again when any of it is new. A card
## the player has dealt with (a room now switched on) is not told again as news.
func _take_news(news: Array[WireCardData]) -> void:
	var before: Array = _news.map(func(c: WireCardData) -> String: return c.key())
	_news = []
	for item: WireCardData in news:
		if _shown.has(item.key()):
			_dismissed[item.key()] = true
			continue
		_news.append(item)
		if not before.has(item.key()):
			_news_left = INFO_SECONDS
	_news_line.show_news(_news)
	_news_line.set_drain(_news_left / INFO_SECONDS)


## Shows the waiting cards or folds them again; opens the log when none waits.
func _on_stack_pressed() -> void:
	if _cards.size() <= VISIBLE:
		log_requested.emit()
		return
	_is_open = not _is_open
	refresh()


func _on_news_pressed(news: WireCardData, action: WireAction) -> void:
	if action.special != &"dismiss":
		press(news, action)
	_dismiss(_news)


## Drops the dismissals whose cards are gone (so a condition that returns shows again).
func _forget_cleared(all: Array[WireCardData]) -> void:
	var live: Dictionary[String, bool] = {}
	for data: WireCardData in all:
		live[data.key()] = true
	for key: String in _dismissed.keys():
		if not live.has(key):
			_dismissed.erase(key)


func _rebuild(state: GameState) -> void:
	for child: Node in _column.get_children():
		_column.remove_child(child)
		child.queue_free()
	var y: float = 0.0
	for data: WireCardData in _shown_cards():
		var card: WireCard = WireDisc.new() if _on_ring else WireCard.new()
		card.position = Vector2(0, y)
		_column.add_child(card)
		var fresh: bool = not _shown.has(data.key())
		_shown[data.key()] = true
		for member: WireCardData in data.group:
			_shown[member.key()] = true
		card.show_card(data, state, fresh)
		card.action_pressed.connect(press)
		if _on_ring:
			(card as WireDisc).stays_open = y == 0.0
		y += WireDisc.PITCH if _on_ring else WireCard.SIZE.y + GAP
	_show_stack(y)
	_news_line.position = Vector2(0, y + _stack.size.y + GAP)


func _shown_cards() -> Array[WireCardData]:
	return _cards.slice(0, OPEN_VISIBLE if _is_open else VISIBLE)


## The key under the cards at [param y]: +N, LESS while open, or the log.
func _show_stack(y: float) -> void:
	var waiting: int = maxi(0, _cards.size() - VISIBLE)
	_stack.visible = true
	_stack.size = Vector2(40, 40) if _on_ring else STACK_SIZE
	_stack.position = Vector2(WireDisc.DISC_R - 20.0 if _on_ring else 0.0, y)
	if waiting == 0:
		_stack.label = ""
		_stack.icon_id = &"log"
		_stack.set_help("WIRE_STACK")
		return
	_stack.label = "WIRE_LESS" if _is_open else "+%d" % waiting
	_stack.icon_id = &""
	_stack.set_help("WIRE_STACK_LESS" if _is_open else "WIRE_STACK_MORE")


## What the cards look like now: kinds, lines, keys and which keys are refused.
func _signature_of(state: GameState) -> String:
	var parts: PackedStringArray = []
	for data: WireCardData in _shown_cards():
		parts.append(data.key())
		parts.append(WireLine.of(data, state))
		if data.kind == &"opening_checklist":
			parts.append(data.detail)
		for action: WireAction in data.actions:
			parts.append("%s:%s" % [action.id, action.refusal(state)])
	parts.append("%d %s" % [_cards.size(), _is_open])
	return "|".join(parts)


static func _signals() -> Array[StringName]:
	return [
		&"request_offered",
		&"request_changed",
		&"incoming_wormhole",
		&"incoming_answered",
		&"incoming_ignored",
		&"contact_pending",
		&"call_missed",
		&"conversation_started",
		&"conversation_ended",
		&"team_returned",
		&"alignment_changed",
		&"world_reported",
		&"research_started",
		&"research_queue_changed",
		&"drone_lost",
		&"candidates_changed",
		&"staff_changed",
		&"power_allocation_changed",
		&"room_built",
		&"document_received",
		&"document_read",
		&"budget_changed",
		&"game_loaded",
	]


func _on_event(
	_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null
) -> void:
	if alerts != null:
		alerts.refresh()
	refresh()
