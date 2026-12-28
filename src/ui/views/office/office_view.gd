class_name OfficeView
extends GameView
## The Office (owner, 2026-12-28): the director's desk in 3D ([OfficeDesk]), on which every thing
## opens a section: the cork board the [RequestBoard], the clipboard the money breakdown, a
## photograph its world's folder, the star globe the Locations, the telephone the Factions, the
## small Ring the [ArtefactScreen], the log its book, the files on the blotter the dossier with
## its HIRE and REJECT stamps, and the tray and the card box Documents and Personnel. A section
## lies over the desk out of focus, with the dividers ([OfficeTabs]) beside it to go straight to
## another. In a blackout the desk is on emergency light.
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
## The sections that are views of their own: the view and its sub-tab.
const FOLDERS: Dictionary[StringName, Array] = {
	&"documents": [ViewSwitcher.ARCHIVE, &"documents"],
	&"personnel": [ViewSwitcher.PERSONNEL, &"roster"],
	&"finances": [ViewSwitcher.COMMAND, &""],
	&"orders": [ViewSwitcher.BASE, BaseSubTabs.ENERGY],
}
## The section each thing on the desk opens.
const THINGS: Dictionary[StringName, StringName] = {
	&"Ledger": &"finances",
	&"Globe": &"worlds",
	&"Board": &"requests",
	&"Orders": &"orders",
	&"Phone": &"factions",
	&"Ring": &"artefacts",
	&"Documents": &"documents",
	&"Files": &"candidates",
	&"Personnel": &"personnel",
	&"Log": &"log",
}

var desk := OfficeDesk.new()
var surface := DeskSurface.new()
var tabs := OfficeTabs.new()
var dossier := CandidateDossier.new()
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
	desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.hide()
	surface.desk = desk
	tabs.hide()
	desk_key.hide()
	for child: Control in [
		desk,
		surface,
		tabs,
		dossier,
		board,
		locations,
		factions,
		log_book,
		location_desk,
		desk_key,
		artefacts
	]:
		add_child(child)
	_connect_parts()
	resized.connect(_layout)
	_layout()


func _connect_parts() -> void:
	desk.thing_pressed.connect(func(thing: StringName) -> void: open_section(THINGS[thing]))
	desk.world_pressed.connect(open_record)
	tabs.tab_opened.connect(open_section)
	desk_key.pressed.connect(_back_to_desk)
	artefacts.closed.connect(_back_to_desk)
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
	dossier.stamped.connect(_on_stamped)
	dossier.closed.connect(_show_desk.bind(true))
	board.moved.connect(_on_stamped)
	board.closed.connect(_show_desk.bind(true))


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
	if desk.visible:
		desk.show_state(state)
	else:
		surface.show_state(state)
		tabs.show_state(state)
	if dossier.visible:
		dossier.show_state(state)
	if board.visible:
		board.show_state(state)
	if factions.visible:
		factions.show_state(state)
	if log_book.visible:
		log_book.show_state(state)
	_sync_desk_key()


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
	var on_desk: Control = dossier.desk_key if dossier.visible else desk.spot(&"Ledger")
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
	desk.visible = on
	surface.visible = not on
	_sync_desk_key()
	if _simulation != null:
		refresh()


## Shows the key back to the desk in the corner of what is open: a book, or the wide drawer.
func _sync_desk_key() -> void:
	desk_key.visible = _has_folder_open()
	tabs.visible = not desk.visible and not artefacts.visible
	tabs.current = _open_section()
	var id: StringName = DeskLayout.BOOK if factions.visible or log_book.visible else &"desk"
	desk_key.position = DeskLayout.region(id, size.x).position + DeskLayout.KEY.position


## True while the Locations drawer, a location's folder, the Factions folder or the Log book
## lies on the desk (the dossier and the board have a key of their own).
func _has_folder_open() -> bool:
	return locations.visible or location_desk.visible or factions.visible or log_book.visible


## The section that lies on the desk, or &"".
func _open_section() -> StringName:
	if locations.visible or location_desk.visible:
		return &"worlds"
	if factions.visible:
		return &"factions"
	if log_book.visible:
		return &"log"
	if board.visible:
		return &"requests"
	return &"personnel" if dossier.visible else &""


## Opens [param section]: one of [constant OfficeTabs.SECTIONS], &"candidates", or &"orders" (the
## Base's Energy, where the first of the opening orders is done).
func open_section(section: StringName) -> void:
	if FOLDERS.has(section):
		var target: Array = FOLDERS[section]
		folder_requested.emit(target[0], target[1])
	else:
		show_sub_tab(&"locations" if section == &"worlds" else section)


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
	DeskLayout.place(tabs, DeskLayout.region(&"tabs", width))
	var folder: Rect2 = DeskLayout.region(&"desk", width)
	board.position = folder.position
	board.size = folder.size
	var book: Rect2 = DeskLayout.region(DeskLayout.BOOK, width)
	for overlay: Control in [dossier, factions, log_book]:
		overlay.position = book.position
		overlay.size = book.size
	for overlay: Control in [locations, location_desk]:
		overlay.position = folder.position + Vector2(0, DRAWER_DROP)
		overlay.size = folder.size - Vector2(0, DRAWER_DROP)
	_sync_desk_key()
