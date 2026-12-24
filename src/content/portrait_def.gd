class_name PortraitDef
extends DefBase
## How to draw a speaker in the dialogue screen's portrait window: a kind (which renderer
## draws it: &"placeholder", a figure drawn in code, &"pixel", the staff's pixel-art portrait
## rolled from a seed, &"alien", the same art for another people, or &"picture", a pixel-art
## picture from a file), that kind's parameters, and whether it is a still (a fixed picture: no
## breathing, blinking or mouth). Later kinds slot in behind the same window
## (docs/content/dialogue-screen.md section 3). Read only at runtime.
## Bible: docs/content/dialogue-screen.md sections 3 and 7

## Kinds a renderer exists for.
const KINDS: Array[StringName] = [&"placeholder", &"pixel", &"alien", &"picture"]
## Picture parameter: the path of a square pixel-art PNG (tools/portraits/ushen_art.py).
const PICTURE_PARAM: String = "picture"
## Pixel parameters, all text: "seed" and "field" roll the record; "sex", "age" and "variant"
## override it. Their values are checked against the appearance lists by the speaker tests
## (content depends on nothing, so not here).
const PIXEL_PARAMS: Array[String] = ["seed", "field", "sex", "age", "variant"]
## Alien parameters, all text: "people" and "role" say who it is, "seed" rolls the traits. Their
## values are checked against AlienLook by the speaker tests.
const ALIEN_PARAMS: Array[String] = ["people", "role", "seed"]
## Places that can stand behind a speaker whatever the call: the Gate hall, the Committee's
## office, and the unknown caller's dark room (CallerPlace).
const PLACES: Array[StringName] = [&"hall", &"office", &"dark_room"]
## Placeholder parameters that are colours.
const COLOUR_PARAMS: Array[String] = ["skin", "hair", "clothing", "accent"]
## Placeholder parameter that is a number from 0 (slight) to 1 (broad).
const BUILD_PARAM: String = "build"

## Which renderer draws it.
@export var kind: StringName = &"placeholder"
## The kind's parameters. Placeholder: "skin", "hair", "clothing", "accent" (Colors) and
## "build" (0..1); any may be left out. Pixel: [constant PIXEL_PARAMS].
## Alien: [constant ALIEN_PARAMS].
@export var params: Dictionary = {}
## A fixed picture shown through the same video look, with no animation.
@export var still: bool = false
## Where the speaker always is (one of [constant PLACES]), drawn behind them; &"" when it is
## wherever the call comes from.
@export var place: StringName = &""
## Pixel and alien only: the speaker sits against the light, so only their outline can be made out.
@export var in_shadow: bool = false


## The colour parameter [param key], or [param fallback] when it is not set.
func colour(key: String, fallback: Color) -> Color:
	var value: Variant = params.get(key)
	return value if value is Color else fallback


## The build, 0..1 (0.5 when not set).
func build() -> float:
	var value: Variant = params.get(BUILD_PARAM)
	if not (value is float or value is int):
		return 0.5
	var number: float = value
	return clampf(number, 0.0, 1.0)


## A known kind and well-formed parameters for it.
func get_content_errors(_defs: Dictionary[StringName, DefBase]) -> Array[String]:
	var errors: Array[String] = []
	if not KINDS.has(kind):
		errors.append("unknown portrait kind '%s'" % kind)
		return errors
	if not place.is_empty() and not PLACES.has(place):
		errors.append("unknown place '%s'" % place)
	if kind == &"picture":
		errors.append_array(_picture_errors())
		return errors
	if kind != &"placeholder":
		errors.append_array(_text_errors(ALIEN_PARAMS if kind == &"alien" else PIXEL_PARAMS))
		return errors
	for key: Variant in params:
		var value: Variant = params[key]
		if COLOUR_PARAMS.has(str(key)):
			if not value is Color:
				errors.append("param '%s' is not a colour" % key)
		elif str(key) == BUILD_PARAM:
			if not _is_unit_number(value):
				errors.append("param 'build' is not a number from 0 to 1")
		else:
			errors.append("unknown param '%s'" % key)
	return errors


static func _is_unit_number(value: Variant) -> bool:
	if not (value is float or value is int):
		return false
	var number: float = value
	return number >= 0.0 and number <= 1.0


func _text_errors(known: Array[String]) -> Array[String]:
	var errors: Array[String] = []
	for key: Variant in params:
		if not known.has(str(key)):
			errors.append("unknown param '%s'" % key)
		elif not params[key] is String:
			errors.append("param '%s' is not text" % key)
	return errors


func _picture_errors() -> Array[String]:
	var errors: Array[String] = []
	var path: Variant = params.get(PICTURE_PARAM)
	if params.size() != 1 or not path is String:
		errors.append("a picture takes one param, 'picture', a path")
	elif not ResourceLoader.exists(str(path)):
		errors.append("picture '%s' does not exist" % path)
	return errors
