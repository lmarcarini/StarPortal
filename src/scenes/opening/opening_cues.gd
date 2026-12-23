class_name OpeningCues
extends RefCounted
## What is written over the opening video, and when: where we are in 1958, where we are today,
## and the title. The words are drawn by the game, not baked into the video, so they follow the
## game's language. Times are seconds into video/opening.ogv (cut in tools/cutscene/film.py).
## Bible: docs/bible/art-and-audio.md#drone-feed-and-cutscenes

## Seconds a line takes to fade in, and to fade out.
const FADE: float = 0.7
## Each line's text key with the second it starts to appear (x) and the second it is gone (y).
const CAPTIONS: Dictionary[StringName, Vector2] = {
	&"OPENING_THEN": Vector2(1.3, 5.2),
	&"OPENING_NOW": Vector2(39.7, 43.2),
}
## The title's key and its seconds.
const TITLE: StringName = &"MENU_TITLE"
const TITLE_SPAN: Vector2 = Vector2(44.4, 48.2)


## The caption on screen at [param time] seconds, or &"" when there is none.
static func caption_at(time: float) -> StringName:
	for key: StringName in CAPTIONS:
		if alpha_in(CAPTIONS[key], time) > 0.0:
			return key
	return &""


## How visible a line with [param span] is at [param time] seconds: 0 to 1.
static func alpha_in(span: Vector2, time: float) -> float:
	return clampf(minf(time - span.x, span.y - time) / FADE, 0.0, 1.0)
