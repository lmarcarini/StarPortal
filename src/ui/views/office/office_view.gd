class_name OfficeView
extends GameView
## The Office (owner, 2026-12-16): the director's desk, drawn top-down over the station area,
## in place of the old folder tabs. Every object on it is a control: the request rail across
## the top (the requests in progress hang there, after the opening orders while the checklist
## is open; its cork board opens the [RequestBoard]), the ledger (opens
## the money breakdown), the field reports (a folder per recent world; opens its record) and
## the filing cabinet in the right panel's slot (Documents, Locations, Factions and Personnel
## open their folder; Artefacts opens the [ArtefactScreen] and Log the Log book over the desk),
## and the candidate files on the leather blotter, which open the dossier with its HIRE and
## REJECT stamps. In a blackout the desk is on emergency light.
## Reads state; a stamp is submitted as a command, and opening something goes out as
## [signal folder_requested] or [signal record_requested], which the switcher follows.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Asks to show [param view_id] on [param section] (a drawer, a sub-tab or a Base mode).
signal folder_requested(view_id: StringName, section: StringName)
## Asks to plan a trip to [param world_id] (a folder's PLAN TRIP).
signal plan_requested(world_id: StringName)
## Asks to dial [param world_id] (a folder's DIAL).
signal dial_requested(world_id: StringName)
## Asks for the team report of the Log book's return [param entry].
signal team_report_requested(entry: LogEntry)
## Asks to read [param document_id] (the Log book's READ).
signal document_requested(document_id: StringName)

## Seconds between two reads of the state while shown.
const POLL_SECONDS: float = 0.5
## How far the Locations drawer and folder sit below the desk's top, clear of the DESK key.
const DRAWER_DROP: float = 20.0
## Drawer to folder and section.
const DRAWER_TARGETS: Dictionary[StringName, Array] = {
	&"documents": [ViewSwitcher.ARCHIVE, &"documents"],
	&"personnel": [ViewSwitcher.PERSONNEL, &"roster"],
}

var surface := DeskSurface.new()
var ledger := LedgerSheet.new()
var cabinet := FilingCabinet.new()
var orders := OpeningOrders.new()
var reports := FieldReports.new()
var files := CandidateFiles.new()
var dossier := CandidateDossier.new()
var rail := RequestRail.new()
var board := RequestBoard.new()
var locations := LocationsDrawer.new()
var location_desk := LocationDesk.new()
var factions := FactionsFolder.new()
var log_book := LogBook.new()
## The key back to the desk while a drawer, folder or book lies on it.
var desk_key: RefKey = DeskBackdrop.back_key("OfficeDesk")
var artefacts := ArtefactScreen.new()

var _simulation: Simulation = null
var _poll: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for child: Control in [
		surface,
		rail,
		orders,
		ledger,
		reports,
		files,
		cabinet,
		dossier,
		board,
		locations,
		factions,
		log_book
	]:
		add_child(child)
	add_child(location_desk)
	desk_key.hide()
	desk_key.pressed.connect(_back_to_desk)
	add_child(desk_key)
	add_child(artefacts)
	artefacts.closed.connect(_back_to_desk)
	ledger.pressed.connect(func() -> void: folder_requested.emit(ViewSwitcher.COMMAND, &""))
	cabinet.drawer_opened.connect(open_drawer)
	orders.open_view.connect(folder_requested.emit)
	reports.record_requested.connect(open_record)
	locations.record_requested.connect(open_record)
	locations.pin_requested.connect(_pin)
	locations.closed.connect(_back_to_desk)
	location_desk.closed.connect(_back_to_desk)
	factions.record_requested.connect(open_record)
	factions.closed.connect(_back_to_desk)
	log_book.record_requested.connect(open_record)
	log_book.report_requested.connect(team_report_requested.emit)
	log_book.document_requested.connect(document_requested.emit)
	log_book.closed.connect(_back_to_desk)
	location_desk.plan_requested.connect(plan_requested.emit)
	location_desk.dial_requested.connect(dial_requested.emit)
	files.pressed.connect(func() -> void: open_dossier(files.get_top()))
	dossier.stamped.connect(_on_stamped)
	dossier.closed.connect(_show_desk.bind(true))
	rail.board_requested.connect(open_board)
	board.moved.connect(_on_stamped)
	board.closed.connect(_show_desk.bind(true))
	resized.connect(_layout)
	_layout()


## Reads [param simulation] (after a start or a load).
func setup(simulation: Simulation) -> void:
	_simulation = simulation
	location_desk.setup(simulation)
	artefacts.setup(simulation)
	refresh()


## Rereads everything on the desk from the state.
func refresh() -> void:
	if _simulation == null:
		return
	var state: GameState = _simulation.state
	surface.set_blackout(PowerAlarm.is_blackout(state))
	ledger.show_state(state)
	cabinet.show_state(state)
	orders.show_state(state)
	reports.show_state(state)
	files.show_state(state)
	rail.show_state(state)
	if dossier.visible:
		dossier.show_state(state)
	if board.visible:
		board.show_state(state)
	if factions.visible:
		factions.show_state(state)
	if log_book.visible:
		log_book.show_state(state)
	_sync_desk_key()
	if dossier.visible or board.visible or desk_key.visible or artefacts.visible:
		for object: Control in [rail, orders, ledger, reports, files]:
			object.visible = false


## Opens the dossier on [param candidate_id] (the first file when empty or unknown).
func open_dossier(candidate_id: StringName) -> void:
	if _simulation == null or _simulation.state.recruitment.candidates.is_empty():
		return
	var state: GameState = _simulation.state
	if state.recruitment.find_candidate(candidate_id) == null:
		candidate_id = state.recruitment.candidates[0].id
	_close_overlays()
	_show_desk(false)
	dossier.open(state, candidate_id)


## Pulls the Locations drawer out over the desk.
func open_locations() -> void:
	if _simulation == null:
		return
	_close_overlays()
	_show_desk(false)
	locations.open(_simulation.state)
	_sync_desk_key()


## Opens the folder of [param world_id] on the desk.
func open_record(world_id: StringName) -> void:
	if _simulation == null:
		return
	_close_overlays()
	_show_desk(false)
	location_desk.open_world(world_id)
	_sync_desk_key()


## Opens the Factions folder over the desk on [param faction_id] (the first when empty).
func open_factions(faction_id: StringName = &"") -> void:
	if _simulation == null:
		return
	_close_overlays()
	_show_desk(false)
	factions.open(_simulation.state, faction_id)
	_sync_desk_key()


## Opens the Log book over the desk on divider [param group] (ALL when empty).
func open_log(group: StringName = &"all") -> void:
	if _simulation == null:
		return
	_close_overlays()
	_show_desk(false)
	log_book.open(_simulation.state, group)
	_sync_desk_key()


## Opens the artefacts screen over the desk.
func open_artefacts() -> void:
	if _simulation == null:
		return
	_close_overlays()
	_show_desk(false)
	artefacts.open()
	if not artefacts.visible:
		_show_desk(true)


## Lays the request board over the desk.
func open_board() -> void:
	if _simulation == null:
		return
	_close_overlays()
	_show_desk(false)
	board.open(_simulation.state)


## Opens [param section] of the desk: &"candidates" opens the dossier, &"requests" the
## request board, &"locations", &"factions", &"artefacts" and &"log" their
## drawer; anything else shows the
## desk.
func show_sub_tab(section: StringName) -> void:
	if section == &"candidates":
		board.close()
		open_dossier(&"")
	elif section == &"requests":
		open_board()
	elif section == &"locations":
		open_locations()
	elif section == &"factions":
		open_factions()
	elif section == &"artefacts":
		open_artefacts()
	elif section == &"log":
		open_log()
	else:
		_close_overlays()
		_show_desk(true)


func get_default_focus() -> Control:
	if artefacts.visible:
		return artefacts.get_close_key()
	if location_desk.visible:
		return location_desk.get_record().get_first_focus()
	if log_book.visible:
		return log_book.get_tabs()[LogBookRules.GROUPS.find(log_book.get_group())]
	if factions.visible and not factions.get_tabs().is_empty():
		return factions.get_tabs()[0]
	if locations.visible and not locations.get_rows().is_empty():
		return locations.get_rows()[0]
	var on_desk: Control = dossier.desk_key if dossier.visible else ledger
	return board.desk_key if board.visible else on_desk


func get_title_key() -> StringName:
	return &"VIEW_OFFICE"


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_SECONDS
		refresh()


func _on_stamped(command: Command) -> void:
	if _simulation == null:
		return
	_simulation.submit(command)
	refresh()


func _show_desk(on: bool) -> void:
	surface.has_rail = on
	for object: Control in [rail, ledger, reports, files]:
		object.visible = on
	_sync_desk_key()
	orders.visible = on and _simulation != null and DeskRules.shows_orders(_simulation.state)


## Shows the key back to the desk in the corner of what is open: a book, or the wide drawer.
func _sync_desk_key() -> void:
	desk_key.visible = _has_folder_open()
	var id: StringName = DeskLayout.BOOK if factions.visible or log_book.visible else &"desk"
	desk_key.position = DeskLayout.region(id, size.x).position + DeskLayout.KEY.position


## True while the Locations drawer, a location's folder, the Factions folder or the Log book
## lies on the desk (the dossier and the board have a key of their own).
func _has_folder_open() -> bool:
	return locations.visible or location_desk.visible or factions.visible or log_book.visible


## Opens [param drawer] of the cabinet (one of [constant FilingCabinet.DRAWERS]).
func open_drawer(drawer: StringName) -> void:
	if drawer == &"worlds":
		open_locations()
		return
	if drawer == &"factions":
		open_factions()
		return
	if drawer == &"artefacts":
		open_artefacts()
		return
	if drawer == &"log":
		open_log()
		return
	var target: Array = DRAWER_TARGETS[drawer]
	folder_requested.emit(target[0], target[1])


## Closes the dossier, the board, the drawer and the open folder.
func _close_overlays() -> void:
	if dossier.visible:
		dossier.close()
	board.close()
	locations.hide()
	location_desk.hide()
	factions.hide()
	log_book.hide()
	artefacts.hide()


func _back_to_desk() -> void:
	_close_overlays()
	_show_desk(true)


func _pin(world_id: StringName, on: bool) -> void:
	var entry: AddressEntry = LocationIndexRules.entry_of(_simulation.state, world_id)
	if entry == null:
		return
	_simulation.submit(PinAddressCommand.create(entry.address_key, on))
	locations.refresh()


func _layout() -> void:
	var width: float = size.x
	ledger.position = DeskLayout.region(&"ledger", width).position - position
	ledger.size = DeskLayout.region(&"ledger", width).size
	var cabinet_rect: Rect2 = DeskLayout.region(&"cabinet", width)
	cabinet.position = cabinet_rect.position
	cabinet.size = cabinet_rect.size
	var blotter: Rect2 = DeskLayout.region(&"files", width)
	files.position = blotter.position
	files.size = blotter.size
	var desk: Rect2 = DeskLayout.region(&"desk", width)
	board.position = desk.position
	board.size = desk.size
	var book: Rect2 = DeskLayout.region(DeskLayout.BOOK, width)
	for overlay: Control in [dossier, factions, log_book]:
		overlay.position = book.position
		overlay.size = book.size
	for overlay: Control in [locations, location_desk]:
		overlay.position = desk.position + Vector2(0, DRAWER_DROP)
		overlay.size = desk.size - Vector2(0, DRAWER_DROP)
	_sync_desk_key()
	var field: Rect2 = DeskLayout.region(&"reports", width)
	reports.position = field.position
	reports.size = field.size
	var rail_rect: Rect2 = DeskLayout.region(&"rail", width)
	orders.position = rail_rect.position + Vector2(24, 22)
	orders.size = Vector2(330, 250)
	rail.position = rail_rect.position
	rail.size = rail_rect.size
