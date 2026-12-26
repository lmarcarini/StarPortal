class_name DestinationCard
extends Button
## One known address in the row of destinations (interface-reference.md section 5): a photo card on
## paper with the world's picture (its address in glyphs until the Drone has taken one), its name,
## when it was last dialled and its status symbols. The chosen card stands raised with an amber
## edge; the one the wormhole is open to has a blue edge and says so. The TEAM key (a mission
## order) and, for a reached world, the RECORD key (Open record: its location record in the
## Archive, M11-06) show on hover or focus, and stay while the pointer is on them. Click or (A)
## selects it; right click, F or the right stick's click flips it to its World Report; U or the
## gamepad's Share button pins it (actions station_flip and station_pin).
## Bible: docs/content/interface-reference.md section 5, docs/content/location-record.md
## section 5

## The card was chosen.
signal selected(card: DestinationCard)
## The card asked to be flipped to its report.
signal flipped(card: DestinationCard)
## The pin was toggled.
signal pin_toggled(card: DestinationCard)
## The card's TEAM key asked for a mission order to its world.
signal order_requested(card: DestinationCard)
## The card's RECORD key asked for its world's location record.
signal record_requested(card: DestinationCard)

## Card size at 100%.
const CARD_SIZE: Vector2 = Vector2(158, 194)
## The paper inside it when not chosen, how far it rises when chosen, and the photo on it.
const PAPER: Rect2 = Rect2(0, 14, 158, 172)
const RISE: float = 10.0
const PHOTO: Rect2 = Rect2(7, 7, 144, 92)
## Size of a glyph on a card with no photo yet.
const GLYPH: Vector2 = Vector2(30, 30)
## Glyphs in a row on it: an address has seven.
const GLYPH_COLUMNS: int = 4
const GLYPH_GAP: int = 4
## Side of the keys on the photo.
const KEY: Vector2 = Vector2(42, 42)
const _PIN: Color = Color8(196, 46, 32)

## When it was last dialled.
var line: String = "":
	set(value):
		line = value
		queue_redraw()
## Whether the wormhole is open to it.
var is_open: bool = false:
	set(value):
		if is_open != value:
			is_open = value
			queue_redraw()

var _destination: GateDestination = null
var _key: String = ""
var _pinned: bool = false
var _thumb: WorldThumb = WorldThumb.new()
var _name: Label = Label.new()
var _glyphs: GridContainer = GridContainer.new()
var _team_key: IconKey = IconKey.new()
var _record_key: IconKey = IconKey.new()


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	toggle_mode = true
	clip_contents = true
	RefKeyLook.clear_boxes(self)


func _ready() -> void:
	custom_minimum_size = CARD_SIZE
	_thumb.size = PHOTO.size
	add_child(_thumb)
	_name.visible = false
	_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(_name)
	_glyphs.columns = GLYPH_COLUMNS
	_glyphs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyphs.add_theme_constant_override(&"h_separation", GLYPH_GAP)
	_glyphs.add_theme_constant_override(&"v_separation", GLYPH_GAP)
	add_child(_glyphs)
	_team_key.name = "TeamKey"
	_team_key.icon_id = &"team"
	_team_key.look = IconKey.Look.DISC
	add_child(_team_key)
	_team_key.custom_minimum_size = KEY
	_team_key.size = KEY
	_team_key.set_help("STATION_ORDER_MISSION")
	_team_key.pressed.connect(func() -> void: order_requested.emit(self))
	_record_key.name = "RecordKey"
	_record_key.icon_id = &"list"
	_record_key.look = IconKey.Look.DISC
	add_child(_record_key)
	_record_key.custom_minimum_size = KEY
	_record_key.size = KEY
	_record_key.set_help("STATION_OPEN_RECORD")
	_record_key.pressed.connect(func() -> void: record_requested.emit(self))
	pressed.connect(func() -> void: selected.emit(self))
	draw.connect(_place_parts)
	_place_parts()
	for hint: Signal in [mouse_entered, focus_entered, focus_exited]:
		hint.connect(_show_team_key)
	# Moving onto a key ends the card's own hover first: wait for the key's, or the keys hide
	# under the pointer and flicker (owner playtest 2026-12-22).
	for left: Signal in [mouse_exited, _team_key.mouse_exited, _record_key.mouse_exited]:
		left.connect(_show_team_key, CONNECT_DEFERRED)
	if _destination != null:
		_render()


## Shows [param destination], the Address Book entry [param key].
func show_destination(destination: GateDestination, key: String, pinned: bool) -> void:
	_destination = destination
	_key = key
	_pinned = pinned
	tooltip_text = ""
	if is_node_ready():
		_render()


## The destination shown.
func get_destination() -> GateDestination:
	return _destination


## The Address Book key.
func get_key() -> String:
	return _key


## True when pinned.
func is_pinned() -> bool:
	return _pinned


func _render() -> void:
	_thumb.show_world(_destination.world_id)
	_name.text = _destination.title
	for child: Node in _glyphs.get_children():
		child.queue_free()
	for glyph: int in _destination.address.coordinates:
		var icon: GlyphIcon = GlyphIcon.new()
		icon.custom_minimum_size = GLYPH
		icon.glyph_index = glyph
		for part: StringName in [&"line_color", &"star_color"]:
			icon.add_theme_color_override(part, Color8(232, 214, 172))
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glyphs.add_child(icon)
	_show_photo()
	_show_team_key()
	queue_redraw()


## The paper's place now: raised while chosen.
func _paper() -> Rect2:
	return Rect2(PAPER.position - Vector2(0, RISE if button_pressed else 0.0), PAPER.size)


## Shows the photo once there is one, else the glyphs. The thumb stays in the tree unseen: it
## fetches the photo itself.
func _show_photo() -> void:
	var has_photo: bool = _thumb.has_picture()
	_thumb.self_modulate.a = 1.0 if has_photo else 0.0
	_glyphs.visible = not has_photo


func _process(_delta: float) -> void:
	if _glyphs.visible == _thumb.has_picture():
		_show_photo()


func _place_parts() -> void:
	var o: Vector2 = _paper().position
	_thumb.position = o + PHOTO.position
	var step: Vector2 = GLYPH + Vector2(GLYPH_GAP, GLYPH_GAP)
	var room: Vector2 = step * Vector2(GLYPH_COLUMNS, 2) - Vector2(GLYPH_GAP, GLYPH_GAP)
	_glyphs.position = o + PHOTO.get_center() - room * 0.5
	_team_key.position = o + Vector2(PAPER.size.x - KEY.x - 10.0, 10)
	_record_key.position = o + Vector2(PAPER.size.x - KEY.x * 2.0 - 16.0, 10)


## The RECORD key (Open record).
func get_record_key() -> IconKey:
	return _record_key


## True while the pointer is on the card or one of its keys.
func _is_pointed_at() -> bool:
	return is_hovered() or _team_key.is_hovered() or _record_key.is_hovered()


func _show_team_key() -> void:
	var near: bool = (
		_is_pointed_at() or has_focus() or _team_key.has_focus() or _record_key.has_focus()
	)
	var reached: bool = _destination != null and not _destination.world_id.is_empty()
	_team_key.visible = near and reached
	_record_key.visible = near and reached


func _gui_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_RIGHT:
		flipped.emit(self)
		accept_event()
		return
	if event.is_action_pressed(&"station_flip"):
		flipped.emit(self)
		accept_event()
	elif event.is_action_pressed(&"station_pin"):
		pin_toggled.emit(self)
		accept_event()


func _draw() -> void:
	if _destination == null:
		return
	var paper: Rect2 = _paper()
	RefPaint.paper(self, paper, Color.TRANSPARENT)
	var o: Vector2 = paper.position
	draw_rect(Rect2(o + PHOTO.position, PHOTO.size), Color8(62, 53, 41))
	_draw_words(o)
	if _pinned:
		draw_circle(o + Vector2(paper.size.x * 0.5, 5), 7.0, Color(0, 0, 0, 0.4))
		draw_circle(o + Vector2(paper.size.x * 0.5, 3), 6.0, _PIN)
	if button_pressed or is_open:
		var edge: Color = RingPaint.CHARGE_GLOW if is_open else RefPaint.AMBER
		draw_rect(paper.grow(1.0), edge, false, 4.0)
	if has_focus(true):
		draw_rect(paper.grow(4.0), RefPaint.AMBER_HI, false, 2.0)
	elif is_hovered() and not button_pressed:
		draw_rect(paper.grow(1.0), Color(RefPaint.AMBER_HI, 0.7), false, 2.0)


## The name, the line under it and the status symbols, on the paper at [param o].
func _draw_words(o: Vector2) -> void:
	var room: float = PAPER.size.x - 20.0
	var title: String = _destination.title
	if title.is_empty():
		title = tr(&"STATION_DEST_UNREACHED")
	var name: RefText = RefText.make(RefText.LABEL, 22, RefPaint.INK)
	if name.width(title) > room:
		name = RefText.make(RefText.LABEL, 18, RefPaint.INK)
	var lines: PackedStringArray = RefFit.wrapped(name, title, room, 2)
	for k: int in lines.size():
		var y: float = 126.0 + (k - (lines.size() - 1) * 0.5) * (name.size + 1.0)
		name.draw(self, o + Vector2(10, y), lines[k], "lm")
	var icons: Array[StringName] = _destination.icons.slice(0, 3)
	for k: int in icons.size():
		var ink: Color = _PIN if icons[k] == &"threat" else Color8(92, 82, 60)
		var at: Vector2 = o + Vector2(PAPER.size.x - 26.0 - k * 20.0, 151)
		RefIcons.draw(self, icons[k], Rect2(at, Vector2(16, 16)), ink)
	var small: RefText = RefText.make(RefText.LABEL_MEDIUM, 16, Color8(92, 82, 60))
	var words: String = tr(&"STATION_DEST_OPEN") if is_open else line
	small.draw(
		self, o + Vector2(10, 159), RefFit.clipped(small, words, room - icons.size() * 20.0), "lm"
	)
