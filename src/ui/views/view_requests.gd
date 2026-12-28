class_name ViewRequests
extends RefCounted
## What the views ask the switcher for: the Gate's first Capacitor Bank (open the Base with its
## ghost), a plan from the World Report (the Gate's mission sheet), a team report from the Log,
## Personnel's show on plan, a destination card's location folder (on the Office desk) and
## the record's Dial (the Gate, dialing). Split out of ViewSwitcher.
## Bible: docs/content/interface-pass.md section 4, docs/content/location-record.md section 5


## Opens the Base with the Capacitor Bank's ghost on the nearest valid spot to
## the Gate Room.
static func capacitor_bank(switcher: ViewSwitcher) -> void:
	if switcher.get_view(ViewSwitcher.BASE) == null:
		return
	var base: BaseView = switcher.get_view(ViewSwitcher.BASE) as BaseView
	if base == null:
		return
	switcher.show_view(ViewSwitcher.BASE)
	base.place_capacitor_bank()


## Opens the Gate station's mission sheet on [param world_id].
static func plan(world_id: StringName, switcher: ViewSwitcher) -> void:
	if switcher.get_view(ViewSwitcher.GATE_ROOM) == null:
		return
	var gate: GateStationView = switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView
	if gate == null:
		return
	switcher.show_view(ViewSwitcher.GATE_ROOM)
	gate.plan_world(world_id)


## Opens the folder of [param world_id] on the Office desk (M18-07).
static func record(world_id: StringName, switcher: ViewSwitcher) -> void:
	var office: OfficeView = switcher.get_view(ViewSwitcher.OFFICE) as OfficeView
	if office == null:
		return
	switcher.show_view(ViewSwitcher.OFFICE)
	office.open_record(world_id)


## Goes back to the Office desk from Documents, Personnel or Finances, and opens
## section [param drawer_id] there (&"" for the bare desk).
static func drawer(drawer_id: StringName, switcher: ViewSwitcher) -> void:
	var office: OfficeView = switcher.get_view(ViewSwitcher.OFFICE) as OfficeView
	if office == null:
		return
	switcher.show_view(ViewSwitcher.OFFICE)
	office.show_sub_tab(&"")
	if not drawer_id.is_empty():
		office.open_section(drawer_id)


## Lets the folders that are views of their own lie on the Office's desk.
static func share_desk(switcher: ViewSwitcher) -> void:
	var office: OfficeView = switcher.get_view(ViewSwitcher.OFFICE) as OfficeView
	if office == null:
		return
	for id: StringName in [ViewSwitcher.PERSONNEL, ViewSwitcher.ARCHIVE, ViewSwitcher.COMMAND]:
		var view: GameView = switcher.get_view(id)
		var backdrop: DeskBackdrop = null if view == null else view.get(&"backdrop")
		if backdrop != null:
			backdrop.surface.desk = office.desk


## Opens the Gate with [param world_id] chosen, and dials it when the Ring is free.
static func dial(world_id: StringName, switcher: ViewSwitcher) -> void:
	var gate: GateStationView = switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView
	if gate == null:
		return
	switcher.show_view(ViewSwitcher.GATE_ROOM)
	if not gate.get_rack().select_world(world_id):
		return
	gate.get_console().dial_if_ready()


## Opens the Archive on [param document_id] (the Log book's READ).
static func document(document_id: StringName, switcher: ViewSwitcher) -> void:
	var archive: ArchiveView = switcher.get_view(ViewSwitcher.ARCHIVE) as ArchiveView
	if archive == null:
		return
	switcher.show_view(ViewSwitcher.ARCHIVE)
	archive.open_document(document_id)


## Opens the Gate with the team report of the Log's return [param entry].
static func team_report(entry: LogEntry, switcher: ViewSwitcher) -> void:
	if switcher.get_view(ViewSwitcher.GATE_ROOM) == null:
		return
	var gate: GateStationView = switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView
	if gate != null:
		gate.show_log_report(entry)


## Shows [param found] (TripFinds), pressed on the report of a team home from [param world_id],
## where it is now: an address on the Gate's rack, a paper in the Archive, what is in Holding in
## the Gate's locker, anything else in the location's folder.
static func find(found: Dictionary, world_id: StringName, switcher: ViewSwitcher) -> void:
	var gate: GateStationView = switcher.get_view(ViewSwitcher.GATE_ROOM) as GateStationView
	if gate == null:
		return
	match found["kind"]:
		TripFinds.ADDRESS:
			switcher.show_view(ViewSwitcher.GATE_ROOM)
			# The portal view covers the rack: step back from it, as its back key does.
			gate.portal.leave()
			gate.get_rack().select_key(str(found["id"]))
			return
		TripFinds.PAPER:
			document(StringName(str(found["id"])), switcher)
			return
	if DebriefFinds.is_in_holding(found, world_id, SimClock.simulation.state):
		switcher.show_view(ViewSwitcher.GATE_ROOM)
		gate.portal.leave()
		gate.get_locker().get_screen().open()
		return
	record(world_id, switcher)


## Opens the Base on [param person_id]'s level with their token selected.
static func show_on_plan(person_id: StringName, switcher: ViewSwitcher) -> void:
	if switcher.get_view(ViewSwitcher.BASE) == null:
		return
	var base: BaseView = switcher.get_view(ViewSwitcher.BASE) as BaseView
	if base == null:
		return
	switcher.show_view(ViewSwitcher.BASE)
	base.get_plan().staff_layer.focus_person(person_id)


## Opens what the Office desk asked for: [param view_id] on [param section] (the Gate's
## artefacts, a Personnel sub-tab, or a Base mode).
static func desk(view_id: StringName, section: StringName, switcher: ViewSwitcher) -> void:
	switcher.show_view(view_id)
	if switcher.current_view_id() != view_id:
		return
	var view: GameView = switcher.get_view(view_id)
	if view is GateStationView and section == &"artefacts":
		(view as GateStationView).get_locker().get_screen().open()
	elif view is PersonnelView:
		(view as PersonnelView).show_sub_tab(section)
	elif view is BaseView and section != &"":
		(view as BaseView).get_sub_tabs().show_tab(section)
