class_name FaceTile
extends Button
## A team member as a face tile (interface-reference.md section 5): a coloured tile with the
## head and shoulders and an injury cross when hurt; the name and role on the hover card.
## A person who works in a room (owner playtest 2026-12-17) shows a base badge and a line on
## the card saying where (show_room_work).
## Bible: docs/content/interface-rethink.md section 4 (Gate, Teams)

## Background colours of a face, picked by the person's id.
const TONES: Array[Color] = [
	Color8(150, 106, 72), Color8(110, 122, 94), Color8(154, 118, 86), Color8(94, 106, 122)
]

var _person: PersonState = null
var _card: HoverCard = null
var _room_work: bool = false


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	RefKeyLook.clear_boxes(self)


func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(68, 68)


## Shows [param person] (null for an empty slot).
func show_person(person: PersonState) -> void:
	_person = person
	var help: String = "" if person == null else "%s · %s" % [person.name, tr(String(person.role))]
	if _card == null:
		_card = HoverCard.attach(self, help if help != "" else "STATION_EMPTY_SLOT")
	else:
		_card.set_text(help)
	queue_redraw()


## The person shown (null for an empty slot).
func get_person() -> PersonState:
	return _person


## Marks the person as working in a room: a base badge on the tile and [param line] under the
## name on the hover card.
func show_room_work(line: String) -> void:
	_room_work = true
	if _card != null and _person != null:
		_card.set_text("%s · %s\n%s" % [_person.name, tr(String(_person.role)), line])
	queue_redraw()


## Draws the face of [param person] (null: an empty slot) in [param rect] on [param item]:
## a coloured tile with an ink edge, the head and the shoulders, and a red mark on someone injured
## unless [param shows_injury] is false (the base does not know: TeamHealth).
static func draw_face(
	item: CanvasItem, rect: Rect2, person: PersonState, shows_injury: bool = true
) -> void:
	if person == null:
		item.draw_rect(rect, Color(RefPaint.INK, 0.4), false, 2.0)
		return
	item.draw_rect(rect, TONES[hash(person.id) % TONES.size()])
	if not person.appearance.is_empty():
		# The real portrait's face window (owner request 2026-11-27: the Base STAFF keys
		# showed the stand-in silhouette while the Personnel office showed the portrait).
		var full: Texture2D = _portrait_of(item, person)
		var window: Rect2 = StaffPortrait.head_window(
			rect.size, PeopleStyle.has_photograph(person.appearance)
		)
		item.draw_texture_rect_region(full, rect, StaffPortrait.on_texture(window, full))
	else:
		_draw_stand_in(item, rect)
	item.draw_rect(rect, RefPaint.INK, false, 2.0)
	if shows_injury and person.is_injured():
		HardwareIcons.draw(
			item, &"injured", Rect2(rect.end.x - 20, rect.position.y + 2, 18, 18), RefPaint.RED
		)


## The portrait of [param person]: the photograph (its empty ground until it is taken; then
## [param item] draws itself again), or the drawing.
static func _portrait_of(item: CanvasItem, person: PersonState) -> Texture2D:
	PeopleStyle.redraw(item)
	if not PeopleStyle.has_photograph(person.appearance):
		return PortraitCache.texture_for(person.id, person.appearance)
	var picture: ImageTexture = PortraitStudio.picture_of(
		person.appearance, PortraitStudio.Kind.SMALL, item.queue_redraw
	)
	return picture if picture != null else PortraitStudio.blank()


## The head-and-shoulders silhouette for a person with no portrait record.
static func _draw_stand_in(item: CanvasItem, rect: Rect2) -> void:
	var s: float = rect.size.x / 52.0
	var head: Vector2 = rect.position + Vector2(26, 18) * s
	item.draw_circle(head, 10.0 * s, Color8(214, 190, 160))
	var body: Vector2 = rect.position + Vector2(26, 48) * s
	item.draw_arc(body, 9.0 * s, PI, TAU, 16, Color8(54, 60, 50), 18.0 * s)


func _draw() -> void:
	draw_face(self, Rect2(Vector2.ZERO, size), _person)
	if _person == null and has_meta(&"slot"):
		var mid: Vector2 = size * 0.5
		var arm: float = minf(size.x, size.y) * 0.18
		var ink := Color(RefPaint.INK, 0.45)
		draw_line(mid - Vector2(arm, 0), mid + Vector2(arm, 0), ink, 2.0)
		draw_line(mid - Vector2(0, arm), mid + Vector2(0, arm), ink, 2.0)
	if _room_work:
		var badge := Rect2(2, size.y - 18, 16, 16)
		draw_rect(badge, RefPaint.PAPER)
		draw_rect(badge, RefPaint.INK, false, 1.0)
		HardwareIcons.draw(self, &"base", badge.grow(-2.0), RefPaint.INK)
	if has_focus(true):
		RefPaint.outline(self, Rect2(Vector2.ZERO, size).grow(3.0), RefPaint.AMBER, 2.0)
