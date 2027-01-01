class_name PersonGait
extends RefCounted
## How one person walks: the shared walk changed by a few numbers. The
## profession (the record's field) sets the main style, a temperament drawn from the person's own
## seed shifts it a little (the game records no personality), age and build add theirs, and an
## injured person limps. The differences are small: they show when people pass each other, and
## nobody looks acted.
## Rules only: [PersonWalk] makes the movement.
## Bible: docs/content/portraits.md

## The numbers of the plain walk; the tables below hold only what differs. "stride" and "arms"
## multiply the legs' and arms' swing; "lean" bends the back forward, "head" the neck, "elbows"
## bends the forearms, "out" holds the arms away, all in degrees;
## "roll" is how far the body rocks from side to side; "bounce" lifts each step, in metres; "feet"
## is how far apart the ankles pass, as a share of the distance between the hips' joints (0 leaves
## them as the model's own walk has them). Nobody's job or build sets the feet wider.
const PLAIN: Dictionary[String, float] = {
	"stride": 1.0,
	"arms": 1.0,
	"lean": 0.0,
	"head": 0.0,
	"elbows": 0.0,
	"out": 0.0,
	"roll": 0.0,
	"bounce": 0.0,
	"feet": 0.72,
}
## By profession: the soldier marches upright; the scientist strolls, bent over a thought; the
## engineer rolls along with the arms wide; the office walks briskly, elbows up; the medic
## hurries, leaning into it.
const BY_FIELD: Dictionary[String, Dictionary] = {
	"military": {"stride": 1.08, "arms": 1.35, "lean": -3.0, "elbows": -8.0},
	"science": {"stride": 0.88, "arms": 0.65, "lean": 3.0, "head": 5.0, "roll": 0.5},
	"engineering": {"stride": 0.97, "arms": 0.95, "out": 4.0, "roll": 2.0},
	"office": {"stride": 0.91, "arms": 0.8, "lean": -1.0, "elbows": 14.0},
	"medicine": {"stride": 1.05, "arms": 1.1, "lean": 3.5, "head": -2.0, "elbows": 12.0},
}
## By temperament, added to the profession's.
const TEMPERS: Array[Dictionary] = [
	{},
	{"stride": 0.04, "arms": 0.15, "bounce": 0.007, "head": -1.5},
	{"stride": -0.04, "arms": -0.1, "lean": 2.0, "head": 3.0},
	{"arms": 0.1, "lean": -2.0, "roll": 0.8, "out": 1.5},
	{"stride": -0.03, "arms": -0.12, "out": -1.0, "roll": -0.3},
]
const OLDER: Dictionary[String, float] = {"stride": -0.08, "lean": 3.0, "arms": -0.1}
const BROAD: Dictionary[String, float] = {"out": 3.0, "roll": 0.6}
## Smallest and largest share of the plain stride and arm swing.
const SHARE_RANGE := Vector2(0.5, 1.6)


## The numbers of [param record]'s walk, [constant PLAIN]'s keys.
static func of(record: Dictionary) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = PLAIN.duplicate()
	var style: Dictionary = BY_FIELD.get(str(record.get("field", "")), {})
	for key: String in style:
		out[key] = style[key]
	_add(out, TEMPERS[temper(record)])
	if AlienFigure.has(record):
		# Other peoples' proportions are not ours: they keep the stance of their models.
		out["feet"] = 0.0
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
