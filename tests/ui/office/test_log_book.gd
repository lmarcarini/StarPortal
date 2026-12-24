## Tests for the Log book (M19-05): after a played session (SILL dialed after a miss, locked,
## horizon record, Drone flight, close) the book lists every entry newest first under day bands;
## a location in a line is a link to its folder; the divider tabs count and narrow the entries,
## FIND searches names and codes; READ and PHOTO keys do what they say; new entries come in at
## the top; the gamepad steps from the tab into the rows; the LOG drawer and the log strip open
## the book on the Office desk, and the Archive keeps Documents and Artefacts.
## Bible: docs/content/m19-factions-and-log.md section 4
extends GdUnitTestSuite

const M15Player := preload("res://tests/gate/m15_player.gd")
const UiInput := preload("res://tests/ui/fixtures/ui_input.gd")
const ShellScript := preload("res://src/scenes/shell/shell.gd")
const SHELL_SCENE: String = "res://src/scenes/shell/shell.tscn"
const MISS_GLYPHS: Array[int] = [35, 24, 29, 10, 19, 22, 3]
const SILL: StringName = &"world_sill"

var _player: M15Player
var _holder: Control = null
var _book: LogBook = null
var _real_locale: String = ""


func before() -> void:
	var defs: GameDefs = GameDefs.from_registry(Registry)
	var built: Result = GameSetup.build_new(ClassicStart.new_game(20261026, defs.balance), defs)
	var simulation: Simulation = built.value
	_player = M15Player.new(simulation)
	_player.step()
	_player.build_bank()
	var miss: GateAddress = _player.address(MISS_GLYPHS)
	_player.wait_for_charge(miss)
	_player.dial(miss)
	var sill: GateAddress = _player.address(M15Player.PUZZLES[0]["glyphs"])
	_player.wait_for_charge(sill)
	_player.dial(sill)
	_player.fly_drone()
	_player.close_wormhole()


func before_test() -> void:
	_real_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	SimClock.start(_player.simulation)
	_holder = Control.new()
	_holder.size = Vector2(1080, 800)
	_book = LogBook.new()
	_book.size = _holder.size
	_holder.add_child(_book)
	add_child(_holder)
	_book.open(_player.state())
	await UiInput.settle(_book)


func after_test() -> void:
	SimClock.stop()
	if is_instance_valid(_holder):
		_holder.free()
	TranslationServer.set_locale(_real_locale)


func _sill() -> String:
	return LocationName.of(SILL, _player.state())


func _lines() -> Array[String]:
	var lines: Array[String] = []
	for entry: LogEntry in _book.get_entries():
		lines.append(LogLineText.line_for(entry, _player.state()))
	return lines


func _first(kind: StringName) -> LogEntry:
	for entry: LogEntry in _book.get_entries():
		if entry.kind == kind:
			return entry
	return null


func test_the_book_lists_every_entry_newest_first() -> void:
	var entries: Array[LogEntry] = _player.state().operations_log.entries
	assert_int(_book.get_entries().size()).is_equal(entries.size())
	assert_object(_book.get_entries()[0]).is_same(entries[-1])
	var lines: Array[String] = _lines()
	assert_str(lines[0]).is_equal("Closed the wormhole to " + _sill())
	assert_bool(lines.has("Locked " + _sill())).is_true()
	assert_bool(lines.has("Dialed: Lock")).is_true()
	assert_str(lines.back()).starts_with("Capacitor bank installed")
	assert_str(_book.get_count_text()).is_equal("%d entries" % entries.size())
	assert_int(_book.get_counts()[&"all"]).is_equal(entries.size())
	assert_object(_book.get_tabs()[0].get_viewport().gui_get_focus_owner()).is_same(
		_book.get_tabs()[0]
	)


func test_day_headings_and_times() -> void:
	assert_str(LogBookRules.day_heading(8)).is_equal("FRIDAY 09 JANUARY 2026")
	assert_str(LogBookRules.time_of(14 * 60 + 20)).is_equal("14:20")
	TranslationServer.set_locale("pt_BR")
	assert_str(LogBookRules.day_heading(0)).is_equal("QUINTA-FEIRA 01 JANEIRO 2026")


## A location named in a line is cut out as a link: "Unnamed location" and its code; a press on
## the row opens its folder; once named, the line carries the given name.
func test_a_location_in_a_line_links_to_its_folder() -> void:
	var lock: LogEntry = _first(&"lock")
	var line: LogBookLine = _book.line_of(lock)
	assert_str(line.before).is_equal("Locked ")
	assert_str(line.name).is_equal("Unnamed location")
	assert_str(line.code).is_equal(AddressCode.of_world(SILL, _player.state()))
	assert_bool(line.unnamed).is_true()
	assert_str(String(line.world_id)).is_equal(String(SILL))
	var asked: Array[StringName] = []
	_book.record_requested.connect(func(id: StringName) -> void: asked.append(id))
	_book.activate(lock)
	assert_array(asked).contains_exactly([SILL])
	var dial: LogEntry = _first(&"dial")
	assert_str(_book.line_of(dial).name).is_empty()
	assert_object(_book.line_of(dial).address).is_not_null()


func test_dividers_count_and_narrow_the_entries() -> void:
	var counts: Dictionary[StringName, int] = _book.get_counts()
	var papers: int = 0
	var gate: int = 0
	for entry: LogEntry in _player.state().operations_log.entries:
		papers += 1 if entry.kind == &"document" else 0
		gate += 1 if LogBookRules.group_of(entry.kind) == &"gate" else 0
	assert_int(counts[&"papers"]).is_equal(papers)
	assert_int(counts[&"gate"]).is_equal(gate)
	_book.choose(&"papers")
	assert_int(_book.get_entries().size()).is_equal(papers)
	_book.set_search("rubbing")
	assert_int(_book.get_entries().size()).is_equal(1)
	assert_str(_book.get_count_text()).is_equal("1 entry")
	_book.choose(&"people")
	assert_array(_book.get_entries()).is_empty()
	assert_str(_book.get_empty_text()).is_equal("No entry matches.")


## FIND matches the location's code, so every SILL entry turns up (its dial too), and nothing
## that names no location.
func test_find_searches_codes() -> void:
	_book.get_find_field().text = AddressCode.of_world(SILL, _player.state())
	_book.get_find_field().text_changed.emit(_book.get_find_field().text)
	assert_array(_lines()).contains(["Locked " + _sill(), "Horizon record taken: " + _sill()])
	assert_bool(_lines().has("Dialed: Lock")).is_true()
	for line: String in _lines():
		assert_str(line).not_contains("Capacitor bank")


func test_open_keys() -> void:
	var document: LogEntry = _first(&"document")
	var drone: LogEntry = _first(&"drone")
	assert_str(String(_book.line_of(document).open)).is_equal(String(LogBookRules.OPEN_READ))
	assert_str(String(_book.line_of(drone).open)).is_equal(String(LogBookRules.OPEN_PHOTO))
	assert_str(String(_book.line_of(_first(&"lock")).open)).is_empty()
	var read: Array[StringName] = []
	_book.document_requested.connect(func(id: StringName) -> void: read.append(id))
	var shown: Array[StringName] = []
	_book.record_requested.connect(func(id: StringName) -> void: shown.append(id))
	_book.activate(document)
	_book.activate(drone)
	assert_array(read).contains_exactly([StringName(str(document.args["document_id"]))])
	assert_array(shown).contains_exactly([drone.world_id])


func test_new_entries_come_in_at_the_top() -> void:
	var before: int = _book.get_entries().size()
	_player.simulation.submit(DeliverDocumentCommand.create(&"doc_mark_caravan"))
	_player.step()
	_book.show_state(_player.state())
	assert_int(_book.get_entries().size()).is_equal(before + 1)
	assert_str(_lines()[0]).starts_with("Received: ")


## A long line wraps onto more ruled lines instead of being cut.
func test_a_long_line_wraps() -> void:
	var long := LogEntry.create(
		1, &"faction", &"", {"reason": "debug", "line": "word ".repeat(60).strip_edges()}
	)
	var line: LogBookLine = LogBookLine.of(long, _player.state())
	var width: float = LogBookPaint.text_width(LogBook.PAGE.size.x, line)
	line.lay_out(width)
	assert_int(line.rows).is_greater(1)
	for i: int in line.words.size():
		assert_float(line.places[i].x + line.word_width(i) - 10.5).is_less_equal(width)


## Gamepad: Down from the open tab reaches the newest row, Down again the next, Up comes back.
func test_gamepad_steps_into_the_rows() -> void:
	var tab: Button = _book.get_tabs()[0]
	var rows: Array[Button] = _book.get_rows()
	assert_int(rows.size()).is_greater(2)
	tab.grab_focus()
	await UiInput.pad(tab, JOY_BUTTON_DPAD_DOWN)
	assert_object(_focused()).is_same(rows[0])
	await UiInput.pad(rows[0], JOY_BUTTON_DPAD_DOWN)
	assert_object(_focused()).is_same(rows[1])
	await UiInput.pad(rows[1], JOY_BUTTON_DPAD_UP)
	assert_object(_focused()).is_same(rows[0])


func _focused() -> Control:
	return _holder.get_viewport().gui_get_focus_owner()


## The LOG drawer and the log strip open the book on the Office desk; Esc goes back; the
## ARTEFACTS drawer opens its screen there, on our Ring; the Archive keeps Documents.
func test_the_drawer_and_the_strip_open_the_book() -> void:
	SimClock.stop()
	_holder.free()
	var shell: ShellScript = (load(SHELL_SCENE) as PackedScene).instantiate() as ShellScript
	shell.new_game_seed = 6
	var runner: GdUnitSceneRunner = scene_runner(shell)
	await runner.await_input_processed()
	var office: OfficeView = shell.view_switcher.get_view(ViewSwitcher.OFFICE) as OfficeView
	shell.view_switcher.show_view(ViewSwitcher.OFFICE)
	office.cabinet.drawer_opened.emit(&"log")
	assert_bool(office.log_book.visible).is_true()
	assert_object(office.get_default_focus()).is_same(office.log_book.get_tabs()[0])
	office.log_book.closed.emit()
	assert_bool(office.log_book.visible).is_false()
	shell.view_switcher.show_view(ViewSwitcher.GATE_ROOM)
	ShellBoot.open_log(shell.view_switcher)
	assert_str(String(shell.view_switcher.current_view_id())).is_equal(String(ViewSwitcher.OFFICE))
	assert_bool(office.log_book.visible).is_true()
	office.cabinet.drawer_opened.emit(&"artefacts")
	assert_str(String(shell.view_switcher.current_view_id())).is_equal(String(ViewSwitcher.OFFICE))
	assert_bool(office.log_book.visible).is_false()
	assert_bool(office.artefacts.visible).is_true()
	assert_str(office.artefacts.get_info().get_text()).contains("The Ring")
	assert_object(office.get_default_focus()).is_same(office.artefacts.get_close_key())
	office.artefacts.get_close_key().activated.emit()
	assert_bool(office.artefacts.visible).is_false()
	assert_bool(office.ledger.visible).is_true()
	var archive: ArchiveView = shell.view_switcher.get_view(ViewSwitcher.ARCHIVE) as ArchiveView
	assert_object(archive.get_node_or_null("%Sections")).is_null()
	shell.free()
	GameStart.reset()


## Act 1 playtest: the glyphs of a dial ran off the page's right edge, because the strip was
## placed by the width it had before its glyphs took theirs.
func test_a_dials_glyphs_stay_on_the_page() -> void:
	var seen: int = 0
	for row: Button in _book.get_rows():
		var strip: AddressStrip = row.get_node_or_null(^"Strip") as AddressStrip
		if strip == null:
			continue
		seen += 1
		var late: Control = strip.get_child(0) as Control
		late.custom_minimum_size.x += 200.0
		await UiInput.settle(_book)
		assert_float(strip.size.x).is_greater(300.0)
		assert_float(strip.get_rect().end.x).is_less(LogBook.PAGE.size.x)
	assert_int(seen).is_greater(0)
