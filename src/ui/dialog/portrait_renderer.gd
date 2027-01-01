class_name PortraitRenderer
extends Control
## Base of the renderers that draw a speaker inside the portrait window, one per PortraitDef
## kind. The window only calls setup(), set_mood(), set_talking() and set_animated(); a new
## kind is one renderer class and one line in [constant KINDS] (or register_kind() in a test).
## Animation uses the renderer's own random stream and runs only while it is visible.
## Bible: docs/content/dialogue-screen.md section 3

## The renderer script of each PortraitDef kind.
const KINDS: Dictionary[StringName, String] = {
	&"placeholder": "res://src/ui/dialog/placeholder_portrait.gd",
	&"pixel": "res://src/ui/dialog/pixel_portrait.gd",
	&"alien": "res://src/ui/dialog/pixel_portrait.gd",
	&"picture": "res://src/ui/dialog/pixel_portrait.gd",
}

## Side of a place's picture, in its own pixels.
const BACKDROP_SIZE: int = 128

static var _extra_kinds: Dictionary[StringName, Script] = {}

## The definition drawn.
var def: PortraitDef = null
## The mood shown (&"neutral" when none).
var mood: StringName = &"neutral"
## The place behind the speaker (PlaceBackdrop, BACKDROP_SIZE pixels a side); null for none.
var backdrop: Texture2D = null
## True while the speaker talks (the mouth moves).
var talking: bool = false
## Idle movement (breathing, blinking) on; off for a still or with reduced motion.
var animated: bool = true
## True once the speaker may be shown as somebody who really moves ([method come_alive]).
var is_alive: bool = false
## Gives what is heard of the speaker's voice, as LivePortrait takes it.
var voice: Callable = Callable()
## The renderer's own random stream.
var rng := RandomNumberGenerator.new()
## False while the window showing it is hidden (it lives in a SubViewport, so its own
## visibility does not follow the screen's).
var on_screen: bool = true


## A renderer for [param portrait] by its kind, set up; null for an unknown kind.
static func create(portrait: PortraitDef) -> PortraitRenderer:
	if portrait == null:
		return null
	var script: Script = _extra_kinds.get(portrait.kind)
	if script == null and KINDS.has(portrait.kind):
		script = load(KINDS[portrait.kind])
	if script == null:
		return null
	var made: Object = (script as GDScript).new()
	var renderer: PortraitRenderer = made as PortraitRenderer
	renderer.setup(portrait)
	return renderer


## Adds or replaces the renderer of [param kind] (tests); a null [param script] removes it.
static func register_kind(kind: StringName, script: Script) -> void:
	if script == null:
		_extra_kinds.erase(kind)
	else:
		_extra_kinds[kind] = script


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
		_refresh_process()


## Draws [param portrait]; seeds the random stream from its id so a speaker always moves alike.
func setup(portrait: PortraitDef) -> void:
	def = portrait
	rng.seed = hash(portrait.id)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


## Shows [param new_mood] (empty means neutral).
func set_mood(new_mood: StringName) -> void:
	mood = &"neutral" if new_mood.is_empty() else new_mood
	queue_redraw()


## Puts [param place] behind the speaker (null: the renderer's own plain ground).
func set_backdrop(place: Texture2D) -> void:
	backdrop = place
	queue_redraw()


## Draws the place over the whole renderer at [param scale] times its size, centred. It keeps
## still while the speaker breathes.
func draw_backdrop(scale: int) -> void:
	var side: float = BACKDROP_SIZE * scale
	var corner := Vector2(floorf((size.x - side) * 0.5), floorf((size.y - side) * 0.5))
	draw_texture_rect(backdrop, Rect2(corner, Vector2(side, side)), false)


## Starts or stops the mouth (a still never talks).
func set_talking(on: bool) -> void:
	talking = on and not def.still
	_refresh_process()
	queue_redraw()


## The speaker moves from now on, where the renderer can show it, and the mouth follows what
## [param heard] gives ([member LivePortrait.voice]). Never for a still.
func come_alive(heard: Callable) -> void:
	is_alive = not def.still
	voice = heard


## Turns idle movement on or off (always off for a still).
func set_animated(on: bool) -> void:
	animated = on and not def.still
	_refresh_process()
	queue_redraw()


## Stops all animation while [param shown] is false (the window is hidden).
func set_on_screen(shown: bool) -> void:
	on_screen = shown
	_refresh_process()


## True when the renderer needs _process: idle movement or a moving mouth.
func wants_process() -> bool:
	return animated or talking


func _refresh_process() -> void:
	set_process(on_screen and is_inside_tree() and is_visible_in_tree() and wants_process())
