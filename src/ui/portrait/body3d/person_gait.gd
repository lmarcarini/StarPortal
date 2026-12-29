class_name PersonGait
extends RefCounted
## How one person walks (trial, 2026-12-29): the shared walk changed by a few numbers. The
## profession (the record's field) sets the main style, a temperament drawn from the person's own
## seed shifts it a little (the game records no personality), age and build add theirs, and an
## injured person limps. Everything is larger than life, so that it reads from the base's camera.
## Rules only: [PersonWalk] makes the movement.
## Bible: docs/content/portraits.md

## The numbers of the plain walk; the tables below hold only what differs. "stride" and "arms"
## multiply the legs' and arms' swing; "lean" bends the back forward, "head" the neck, "elbows"
## bends the forearms, "out" holds the arms away and "wide" the feet apart, all in degrees;
## "roll" is how far the body rocks from side to side; "bounce" lifts each step, in metres.
const PLAIN: Dictionary[String, float] = {
	"stride": 1.0,
	"arms": 1.0,
	"lean": 0.0,
	"head": 0.0,
	"elbows": 0.0,
	"out": 0.0,
	"wide": 0.0,
	"roll": 0.0,
	"bounce": 0.0,
}
## By profession: the soldier marches upright; the scientist strolls, bent over a thought; the
## engineer rolls along with the arms wide; the office walks briskly, elbows up; the medic
## hurries, leaning into it.
const BY_FIELD: Dictionary[String, Dictionary] = {
	"military": {"stride": 1.12, "arms": 1.7, "lean": -6.0, "elbows": -14.0},
	"science": {"stride": 0.8, "arms": 0.45, "lean": 7.0, "head": 9.0, "roll": 1.0},
	"engineering": {"stride": 0.95, "arms": 0.9, "out": 9.0, "wide": 4.0, "roll": 5.0},
	"office": {"stride": 0.84, "arms": 0.7, "lean": -2.0, "elbows": 38.0},
	"medicine": {"stride": 1.08, "arms": 1.15, "lean": 8.0, "head": -4.0, "elbows": 30.0},
}
## By temperament, added to the profession's.
const TEMPERS: Array[Dictionary] = [
	{},
	{"stride": 0.08, "arms": 0.3, "bounce": 0.018, "head": -3.0},
	{"stride": -0.08, "arms": -0.2, "lean": 4.0, "head": 6.0},
	{"arms": 0.2, "lean": -4.0, "roll": 2.0, "out": 3.0},
	{"stride": -0.05, "arms": -0.25, "out": -2.0, "roll": -0.5},
]
const OLDER: Dictionary[String, float] = {"stride": -0.12, "lean": 5.0, "arms": -0.15}
const BROAD: Dictionary[String, float] = {"out": 4.0, "wide": 2.0, "roll": 1.5}
## Smallest and largest share of the plain stride and arm swing.
const SHARE_RANGE := Vector2(0.4, 2.0)


## The numbers of [param record]'s walk, [constant PLAIN]'s keys.
static func of(record: Dictionary) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = PLAIN.duplicate()
	var style: Dictionary = BY_FIELD.get(str(record.get("field", "")), {})
	for key: String in style:
		out[key] = style[key]
	_add(out, TEMPERS[temper(record)])
	if record.get("age") == "older":
		_add(out, OLDER)
	if record.get("build") == "broad":
		_add(out, BROAD)
	for key: String in ["stride", "arms"]:
		out[key] = clampf(out[key], SHARE_RANGE.x, SHARE_RANGE.y)
	return out


## Which of [constant TEMPERS] a person has, always the same one.
static func temper(record: Dictionary) -> int:
	return posmod(PersonLook.own_seed(record), TEMPERS.size())


static func _add(to: Dictionary[String, float], change: Dictionary) -> void:
	for key: String in change:
		var more: float = change[key]
		to[key] += more
