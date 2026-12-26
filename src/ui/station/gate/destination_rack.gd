class_name DestinationRack
extends Control
## Where to go (interface-reference.md section 5, ring_gate_where): every Address Book entry as a
## photo card on paper in one row in rack order, bottom right, the chosen one raised with an amber
## edge; an arrow at an end that has more; NEW ADDRESS above them. The hall shows between the
## cards: nothing stands behind them.
## The filter (all, with team, unvisited) is kept as a method; there is no key for it.
## Bible: docs/content/interface-reference.md section 5

## A card was chosen: put [param destination] on the monitor.
signal destination_selected(destination: GateDestination)
## + NEW ADDRESS was pressed: open the alien panel.
signal new_address_requested
## A card's TEAM key asked for a mission order to [param destination].
signal order_requested(destination: GateDestination)
## A card was flipped: show the report of [param world_id] (&"" for none) with the note of
## Address Book entry [param key].
signal report_requested(world_id: StringName, key: String)
## A card's RECORD key asked for the location record of [param world_id].
signal record_requested(world_id: StringName)

const _FILTER_ICONS: Array[StringName] = [&"base", &"team", &"probed"]
const _FILTER_HELP: Array[String] = [
	"STATION_FILTER_ALL", "STATION_FILTER_TEAM", "STATION_FILTER_UNVISITED"
]

## Top of the row of cards and the gap between two.
const CARDS_TOP: float = 42.0
const GAP: int = 12
## NEW ADDRESS, from the panel's right edge, and the arrows' side.
const NEW_SIZE: Vector2 = Vector2(176, 40)
const ARROW: float = 40.0
## Room for each card's shadow and focus ring inside the scrolled row.
const _EDGE: float = 6.0

var _simulation: Simulation = null
var _filter: DestinationText.Filter = DestinationText.Filter.ALL
var _selected_key: String = ""
var _filter_key: IconKey = IconKey.new()
var _scroll: ScrollContainer = ScrollContainer.new()
var _cards: HBoxContainer = HBoxContainer.new()
var _new: RefKey = RefKey.new()
var _back: RefKey = RefKey.new()
var _on: RefKey = RefKey.new()
var _selected: GateDestination = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_filter_key.name = "FilterKey"
	_filter_key.visible = false
	_filter_key.pressed.connect(cycle_filter)
	add_child(_filter_key)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_cards.add_theme_constant_override(&"separation", GAP)
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override(&"margin_left", int(_EDGE))
	margin.add_theme_constant_override(&"margin_right", int(_EDGE))
	margin.add_child(_cards)
	_scroll.add_child(margin)
	add_child(_scroll)
	_new.name = "NewAddress"
	_new.skin = RefKey.Finish.WORD
	_new.label = "STATION_NEW_ADDRESS_KEY"
	_new.label_size = 25
	_new.set_help("STATION_NEW_ADDRESS")
	_new.pressed.connect(new_address_requested.emit)
	add_child(_new)
	_add_arrow(_back, "Back", &"arrow_left", -1)
	_add_arrow(_on, "On", &"arrow", 1)
	resized.connect(_layout)
	_layout()
	_show_filter()


func _enter_tree() -> void:
	EventBus.address_book_changed.connect(rebuild)
	EventBus.world_status_changed.connect(_on_world_changed)


func _exit_tree() -> void:
	EventBus.address_book_changed.disconnect(rebuild)
	EventBus.world_status_changed.disconnect(_on_world_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		rebuild()


## Reads [param simulation]'s Address Book.
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_selected_key = ""
	rebuild()


## Rebuilds the cards from the Address Book.
func rebuild() -> void:
	if _simulation == null or not is_node_ready():
		return
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	var state: GameState = _simulation.state
	for entry: AddressEntry in DestinationText.ordered(state, _filter):
		var card: DestinationCard = DestinationCard.new()
		card.show_destination(destination_of(entry, state), entry.address_key, entry.pinned)
		card.line = DestinationText.last_line(entry, state)
		card.button_pressed = entry.address_key == _selected_key
		card.selected.connect(_on_selected)
		card.flipped.connect(_on_flipped)
		card.pin_toggled.connect(_on_pin)
		card.order_requested.connect(
			func(c: DestinationCard) -> void: order_requested.emit(c.get_destination())
		)
		card.record_requested.connect(
			func(c: DestinationCard) -> void: record_requested.emit(c.get_destination().world_id)
		)
		_cards.add_child(card)


## The cards in order.
func get_cards() -> Array[DestinationCard]:
	var out: Array[DestinationCard] = []
	for child: Node in _cards.get_children():
		if child is DestinationCard and not child.is_queued_for_deletion():
			out.append(child as DestinationCard)
	return out


## Moves to the next filter.
func cycle_filter() -> void:
	_filter = ((_filter + 1) % _FILTER_ICONS.size()) as DestinationText.Filter
	_show_filter()
	rebuild()


## The filter in use.
func get_filter() -> DestinationText.Filter:
	return _filter


## The destination that opens [param world_id] in [param state]: its Address Book entry, else its
## address in the galaxy; null for a world unknown to both.
static func destination_to(world_id: StringName, state: GameState) -> GateDestination:
	for entry: AddressEntry in state.address_book.entries:
		if entry.world_id == world_id:
			return destination_of(entry, state)
	var galaxy: GalaxyCatalogue = state.galaxy
	if galaxy == null or galaxy.get_world(world_id) == null:
		return null
	var address: GateAddress = galaxy.address_of(world_id, galaxy.home().origin_glyph)
	return GateDestination.of(address, "", world_id)


## The destination for [param entry].
static func destination_of(entry: AddressEntry, state: GameState) -> GateDestination:
	var d: GateDestination = GateDestination.of(
		DestinationText.address_of(entry), DestinationText.title_of(entry, state), entry.world_id
	)
	d.icons = DestinationText.icons_of(entry, state)
	return d


func _show_filter() -> void:
	_filter_key.icon_id = _FILTER_ICONS[_filter]
	_filter_key.set_help(_FILTER_HELP[_filter])


func _on_selected(card: DestinationCard) -> void:
	_selected_key = card.get_key()
	_selected = card.get_destination()
	for other: DestinationCard in get_cards():
		other.set_pressed_no_signal(other == card)
		other.queue_redraw()
	destination_selected.emit(card.get_destination())


## Selects the card of [param world_id] as if it were clicked; returns false when no card
## shows that world.
func select_world(world_id: StringName) -> bool:
	for card: DestinationCard in get_cards():
		if card.get_destination().world_id == world_id:
			card.set_pressed_no_signal(true)
			_on_selected(card)
			return true
	return false


## Selects the card of address [param key] as if it were clicked, showing every destination when
## the filter hides it, and scrolls to it; false when the Address Book has no such address.
func select_key(key: String) -> bool:
	if _filter != DestinationText.Filter.ALL:
		_filter = DestinationText.Filter.ALL
		_show_filter()
	rebuild()
	for card: DestinationCard in get_cards():
		if card.get_key() == key:
			card.set_pressed_no_signal(true)
			_on_selected(card)
			_scroll.ensure_control_visible.call_deferred(card)
			return true
	return false


## The destination chosen, or null.
func get_selected() -> GateDestination:
	return _selected


## The top right corner of the keys that stand left of NEW ADDRESS (the locker's).
func locker_place() -> Vector2:
	return Vector2(size.x - NEW_SIZE.x - 20.0, -8.0)


## Scrolls the row a card on ([param way] 1) or back (-1).
func step(way: int) -> void:
	_scroll.scroll_horizontal += way * roundi(DestinationCard.CARD_SIZE.x + GAP)


func _add_arrow(key: RefKey, title: String, icon: StringName, way: int) -> void:
	key.name = title
	key.skin = RefKey.Finish.DISC
	key.icon_id = icon
	key.focus_mode = Control.FOCUS_NONE
	key.size = Vector2(ARROW, ARROW)
	key.pressed.connect(step.bind(way))
	add_child(key)


func _layout() -> void:
	_new.position = Vector2(size.x - NEW_SIZE.x, -4.0)
	_new.size = NEW_SIZE
	_scroll.position = Vector2(-_EDGE, CARDS_TOP)
	_scroll.size = Vector2(size.x + _EDGE * 2.0, DestinationCard.CARD_SIZE.y)
	var y: float = CARDS_TOP + (DestinationCard.CARD_SIZE.y - ARROW) * 0.5
	_back.position = Vector2(-ARROW * 0.5, y)
	_on.position = Vector2(size.x - ARROW * 0.6, y)
	queue_redraw()


func _process(_delta: float) -> void:
	if _simulation == null:
		return
	for card: DestinationCard in get_cards():
		card.is_open = DestinationText.is_open(card.get_destination(), _simulation.state)
	var bar: HScrollBar = _scroll.get_h_scroll_bar()
	_back.visible = bar.value > 1.0
	_on.visible = bar.value + bar.page < bar.max_value - 1.0


func _draw() -> void:
	var title: RefText = RefText.make(RefText.LABEL, 27, RefPaint.TEXT, 1.0)
	var words: String = tr(&"STATION_WHERE_TO")
	RingPaint.soft_dark(self, Rect2(-12, -2, title.width(words) + 24.0, 34), 0.55)
	title.draw_soft(self, Vector2(0, 14), words, "lm")


func _on_flipped(card: DestinationCard) -> void:
	report_requested.emit(card.get_destination().world_id, card.get_key())


func _on_pin(card: DestinationCard) -> void:
	if _simulation != null:
		_simulation.submit(PinAddressCommand.create(card.get_key(), not card.is_pinned()))


func _on_world_changed(_world_id: StringName, _status: int) -> void:
	rebuild()
