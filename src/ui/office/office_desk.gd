class_name OfficeDesk
extends Control
## What the Office opens on: the director's desk in 3D ([DeskStage]) with a [DeskSpot] over every
## thing on it. The cork board holds the requests in progress (the opening orders hang over them
## while the checklist is open), the clipboard the ledger, the photographs the worlds that changed
## last, the blotter the candidates' files; the tray, the card box, the log, the telephone, the
## star globe and the small Ring open Documents, Personnel, the Log, Factions, Locations and
## Artefacts. Reads the state; what a press opens is the Office view's to do.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## The player pressed [param thing] (OfficeDesk3D.THINGS; never a photograph).
signal thing_pressed(thing: StringName)
## The player pressed the photograph of [param world_id].
signal world_pressed(world_id: StringName)

## Requests on the board at most, papers in the tray, files on the blotter.
const CARDS: int = 3
const PAPERS: int = 3
const FILES: int = 3
## The things in reading order, for the keyboard and the gamepad.
const ORDER: Array[StringName] = [
	&"Ledger",
	&"Globe",
	&"Board",
	&"Orders",
	&"Phone",
	&"Ring",
	&"Documents",
	&"Photo1",
	&"Photo2",
	&"Photo3",
	&"Files",
	&"Personnel",
	&"Log",
]

var stage := DeskStage.new()
var ledger := LedgerSheet.new()
var orders := OrdersSheet.new()
var top_file := CandidateSheet.new()

var _spots: Dictionary[StringName, DeskSpot] = {}
var _cards: Array[RequestCard] = []
var _photos: Array[WorldPhoto] = []
var _shown_cards: int = 0
var _worlds: Array[StringName] = []
var _blackout: bool = false
var _laid: bool = false
var _state: GameState = null


func _init() -> void:
	name = &"OfficeDesk"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stage)
	for thing: StringName in ORDER:
		var spot: DeskSpot = DeskSpot.make(thing, stage)
		spot.pressed.connect(_on_pressed.bind(thing))
		_spots[thing] = spot
		add_child(spot)
	for k: int in CARDS:
		var card := RequestCard.new()
		card.has_pin = false
		_cards.append(card)
	for k: int in FieldReportRules.SHOWN:
		_photos.append(WorldPhoto.new())
	resized.connect(_layout)
	visibility_changed.connect(_on_visibility_changed)


## Puts the desk as [param state] has it.
func show_state(state: GameState) -> void:
	_state = state
	if is_visible_in_tree():
		lay_sheets()
	if _laid:
		_put(state)


func _put(state: GameState) -> void:
	set_blackout(PowerAlarm.is_blackout(state))
	ledger.show_state(state)
	_show_requests(state)
	_show_worlds(state)
	_show_people(state)
	var unread: int = DeskRules.unread_documents(state)
	stage.get_scene().show_first("PaperStack", mini(unread, PAPERS))
	stage.get_scene().show_first("Paper", mini(unread, PAPERS))
	_say(state, unread)
	stage.wake()


## Switches the desk to the emergency light, or back to its lamp.
func set_blackout(on: bool) -> void:
	if on == _blackout:
		return
	_blackout = on
	stage.get_scene().set_blackout(on)
	stage.wake()


## Whether the emergency light is on.
func is_blackout() -> bool:
	return _blackout


## The spot over [param thing].
func spot(thing: StringName) -> DeskSpot:
	return _spots[thing]


## The requests pinned on the board, left to right.
func get_cards() -> Array[RequestCard]:
	return _cards.slice(CARDS - _shown_cards)


## The photographs on the desk, the last changed world first.
func get_photos() -> Array[WorldPhoto]:
	return _photos.slice(0, _worlds.size())


## Lays the sheets on the desk the first time it is shown (or drawn while loading).
func lay_sheets() -> void:
	if _laid:
		return
	_laid = true
	stage.lay_sheet("PageLedger", ledger, LedgerSheet.SIZE)
	stage.lay_sheet("PageOrders", orders, OrdersSheet.SIZE)
	stage.lay_sheet("PageFile", top_file, CandidateSheet.SIZE)
	for k: int in CARDS:
		stage.lay_sheet("PageCard%d" % (k + 1), _cards[k], RequestCard.SIZE)
	for k: int in _photos.size():
		stage.lay_sheet("PagePhoto%d" % (k + 1), _photos[k], WorldPhoto.SIZE)
	for k: int in PAPERS:
		stage.lay_sheet("Paper%d" % (k + 1), DeskLabel.new(), DeskLabel.LETTER)
	var words: Array[StringName] = [&"DESK_DRAWER_DOCUMENTS", &"DESK_DRAWER_PERSONNEL"]
	stage.lay_sheet("PageDocuments", DeskLabel.make(words[0]), DeskLabel.HOLDER)
	stage.lay_sheet("PagePersonnel", DeskLabel.make(words[1]), DeskLabel.HOLDER)
	stage.lay_sheet("PageLog", DeskLabel.make(&"DESK_DRAWER_LOG"), DeskLabel.COVER)
	_layout()
	if _state != null:
		_put(_state)


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		lay_sheets()
		stage.wake()


func _on_pressed(thing: StringName) -> void:
	var photo: int = [&"Photo1", &"Photo2", &"Photo3"].find(thing)
	if photo < 0:
		thing_pressed.emit(thing)
	elif photo < _worlds.size():
		world_pressed.emit(_worlds[photo])


func _layout() -> void:
	if not _laid or size.x < 1.0:
		return
	for thing: StringName in _spots:
		_spots[thing].fit(size)


## Pins the requests in progress from the right, so the orders can hang over the other places.
func _show_requests(state: GameState) -> void:
	var memo: bool = DeskRules.shows_orders(state)
	var room: int = 1 if memo else CARDS
	var records: Array[RequestRecord] = RequestBoardRules.rail(state).slice(0, room)
	records.append_array(
		RequestBoardRules.cards(state, RequestBoardRules.ACCEPTED).slice(0, room - records.size())
	)
	_shown_cards = records.size()
	for k: int in CARDS:
		var from_right: int = CARDS - 1 - k
		var shown: bool = from_right < records.size()
		stage.get_scene().part("Card%d" % (k + 1)).visible = shown
		if shown:
			_cards[k].show_record(state, records[records.size() - 1 - from_right])
	orders.show_state(state)
	stage.get_scene().part("Orders").visible = memo
	_spots[&"Orders"].visible = memo


func _show_worlds(state: GameState) -> void:
	_worlds = FieldReportRules.recent_worlds(state)
	stage.get_scene().show_first("Photo", _worlds.size())
	for k: int in _photos.size():
		var spot_of: DeskSpot = _spots[StringName("Photo%d" % (k + 1))]
		spot_of.visible = k < _worlds.size()
		if k < _worlds.size():
			_photos[k].show_world(state, _worlds[k])
			spot_of.say(RecordText.title(state, _worlds[k]), DeskText.world_line(state, _worlds[k]))


func _show_people(state: GameState) -> void:
	var candidates: Array[CandidateState] = state.recruitment.candidates
	stage.get_scene().show_first("File", mini(candidates.size(), FILES))
	top_file.show_candidate(null if candidates.is_empty() else candidates[0])
	_spots[&"Files"].disabled = candidates.is_empty()


## Names every thing, with one line on what is in it.
func _say(state: GameState, unread: int) -> void:
	for thing: StringName in DeskText.TITLES:
		_spots[thing].say(tr(DeskText.TITLES[thing]), DeskText.line(state, thing, unread))
