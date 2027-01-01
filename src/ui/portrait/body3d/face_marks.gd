class_name FaceMarks
extends RefCounted
## The places of one 3D person's face that its moves ([FaceMoves]) turn about, in metres of the
## figure's mesh: the mouth's middle and corner, the chin, the eyes and the joint of the jaw. A
## person's are read off the points of the head after its shapes were pushed; those of other peoples
## are where tools/aliens/ put them.
## Bible: docs/content/portraits.md ("Moving faces")

## The points of a neutral head, by sex: the mouth's middle and left corner, and the chin.
const PEOPLE: Dictionary[String, Array] = {
	"male":
	[Vector3(0.0, 1.5577, 0.1569), Vector3(0.0262, 1.5565, 0.1391), Vector3(0.0, 1.5242, 0.1540)],
	"female":
	[Vector3(0.0, 1.4276, 0.1588), Vector3(0.0229, 1.4284, 0.1435), Vector3(0.0, 1.3968, 0.1457)],
}
## The same of other peoples, with the left eye's middle, its radius, the thickness of its lid and
## how large the features are beside a person's.
const OTHERS: Dictionary[String, Array] = {
	"oru":
	[
		Vector3(0.0, 1.237, 0.225),
		Vector3(0.196, 1.182, 0.075),
		Vector3(0.0, 1.130, 0.200),
		Vector3(0.128, 1.335, 0.158),
		0.0350,
		0.0035,
		1.7
	],
	"ossar":
	[
		Vector3(0.0, 1.722, 0.125),
		Vector3(0.049, 1.722, 0.095),
		Vector3(0.0, 1.690, 0.115),
		Vector3(0.041, 1.812, 0.112),
		0.0205,
		0.0020,
		0.9
	],
	"ushen":
	[
		Vector3(0.0, 1.790, 0.190),
		Vector3(0.030, 1.790, 0.170),
		Vector3(0.0, 1.740, 0.160),
		Vector3(0.051, 1.895, 0.196),
		0.0285,
		0.0035,
		1.0
	],
}
## The mouths of other peoples are a crease that does not part: how far below its middle the line
## dips on the way to the corner, how soft the crease is, both in metres, and how far the jaw goes
## beside a person's.
const CREASES: Dictionary[String, Array] = {
	"oru": [0.012, 0.007, 0.45], "ossar": [0.0, 0.0015, 0.9], "ushen": [0.0, 0.0, 0.0]
}
## The radius of a person's eyeball and the thickness of the lid on it ([PersonEyes]).
const BALL: float = 0.0297
const LID: float = 0.0009
## Peoples whose mouth is never seen.
const COVERED: Array[String] = ["ushen"]

var middle := Vector3.ZERO
var corner := Vector3.ZERO
var chin := Vector3.ZERO
## The middle of the left eyeball.
var eye := Vector3.ZERO
var ball: float = BALL
var lid: float = LID
## The features' size beside a person's.
var size: float = 1.0
## The joint the jaw turns about: its height and depth.
var hinge := Vector2.ZERO
var has_mouth: bool = true
## See [constant CREASES].
var dip: float = 0.0
var crease: float = 0.0
var throw: float = 1.0
## True for a person's own head, whose mouth is hollow.
var is_human: bool = true


## The marks of [param record]'s face, from its [param skin] and the neutral pieces [param models].
static func of(
	record: Dictionary, skin: PersonMesh.Joined, models: Dictionary[String, PersonPieces.Piece]
) -> FaceMarks:
	var marks := FaceMarks.new()
	if AlienFigure.has(record):
		marks._read_other(str(record["people"]))
	else:
		marks._read_person(record, skin, models)
	marks.hinge = Vector2(
		lerpf(marks.middle.y, marks.eye.y, 0.55), lerpf(marks.middle.z, marks.eye.z, 0.5) * 0.15
	)
	return marks


## The marks of a neutral head, before any shape is pushed.
static func neutral(record: Dictionary) -> FaceMarks:
	var marks := FaceMarks.new()
	var places: Array = PEOPLE["female" if record.get("sex") == "female" else "male"]
	marks.middle = places[0]
	marks.corner = places[1]
	marks.chin = places[2]
	return marks


## The height of the line of the mouth [param across] metres from the middle.
func line(across: float) -> float:
	var share: float = minf(1.0, absf(across) / corner.x)
	var dips: float = dip * (1.0 - cos(share * PI))
	return middle.y - dips + (corner.y - middle.y + 2.0 * dip) * share * share * share


func _read_other(people: String) -> void:
	var places: Array = OTHERS[people]
	middle = places[0]
	corner = places[1]
	chin = places[2]
	eye = places[3]
	ball = places[4]
	lid = places[5]
	size = places[6]
	has_mouth = not people in COVERED
	var mouth: Array = CREASES[people]
	dip = mouth[0]
	crease = mouth[1]
	throw = mouth[2]
	is_human = false


func _read_person(
	record: Dictionary, skin: PersonMesh.Joined, models: Dictionary[String, PersonPieces.Piece]
) -> void:
	var head: PackedVector3Array = models["head"].arrays[Mesh.ARRAY_VERTEX]
	var start: int = skin.start_of("head")
	var found: Array[Vector3] = []
	for place: Vector3 in PEOPLE["female" if record.get("sex") == "female" else "male"]:
		found.append(skin.points[start + _nearest(head, place)])
	middle = found[0]
	corner = found[1]
	chin = found[2]
	var balls: PackedVector3Array = models["eyes"].arrays[Mesh.ARRAY_VERTEX]
	eye = PersonEyes.of(balls).left()


static func _nearest(points: PackedVector3Array, place: Vector3) -> int:
	var best: int = 0
	for i: int in points.size():
		if points[i].distance_squared_to(place) < points[best].distance_squared_to(place):
			best = i
	return best
