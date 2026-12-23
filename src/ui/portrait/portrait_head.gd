class_name PortraitHead
extends RefCounted
## The measures of one person's head on the 96×96 portrait: the outline row by row, and where
## the eyes, nose and mouth sit. They come from the appearance record ("sex", "age", "head",
## "face_width", "jaw", "nose") plus small offsets from the record's own seeded generator, so
## two people with the same options still differ a little. The head is turned slightly to the
## viewer's left, toward the light: the features and chin sit left of the skull's middle.
## Bible: docs/content/portraits.md ("The appearance record")

const CX: float = 48.0
## Top of the skull and row of the eyes.
const TOP: int = 14
const EYE: int = 39
## Pixels the face's features and the chin are turned to the viewer's left.
const TURN: float = 2.0
## Roundness of the skull's outline (2 is an ellipse).
const ROUND: float = 2.3
const _HALF: Dictionary[String, float] = {"round": 19.5, "oval": 18.0, "square": 19.0, "long": 17.0}
const _CHIN: Dictionary[String, int] = {"round": 62, "oval": 64, "square": 63, "long": 66}
## Share of the half-width at the jaw corner, above the chin and at the chin.
const _JAW: Dictionary[String, Vector3] = {
	"narrow": Vector3(0.82, 0.55, 0.26),
	"angular": Vector3(0.89, 0.62, 0.30),
	"broad": Vector3(0.94, 0.72, 0.40),
}

var female: bool = false
var older: bool = false
var young: bool = false
## Half-width at the eyes, and the row of the chin.
var half: float = 18.0
var chin: int = 64
## Centre column of the features.
var fx: int = 46
## Columns from fx to each eye's centre, and rows of the nose's base and the mouth.
var eye_dx: int = 8
var nose_y: int = 51
var mouth_y: int = 56
## First and last face column of each row (left > right where there is no face).
var left := PackedInt32Array()
var right := PackedInt32Array()

var _jaw: Vector3 = Vector3.ZERO


func _init(record: Dictionary, rng: RandomNumberGenerator) -> void:
	female = str(record.get("sex", "")) == "female"
	older = str(record.get("age", "")) == "older"
	young = str(record.get("age", "")) == "young"
	var shape: String = str(record.get("head", "oval"))
	var offset: float = float(str(record.get("face_width", 0)))
	half = _HALF.get(shape, 18.0) + offset * 0.8 - (1.0 if female else 0.0)
	chin = _CHIN.get(shape, 64) - (1 if female else 0)
	_jaw = _JAW.get(str(record.get("jaw", "")), _JAW["angular"])
	if female:
		_jaw = Vector3(_jaw.x - 0.07, _jaw.y - 0.12, _jaw.z - 0.10)
	fx = int(CX - TURN)
	eye_dx = 8 if half >= 18.0 else 7
	var nose: String = str(record.get("nose", ""))
	nose_y = EYE + (10 if nose == "short" else 13 if nose == "long" else 11)
	mouth_y = nose_y + 5 + (rng.randi_range(0, 1) if chin - nose_y > 13 else 0)
	_build_rows()


## Half-width of the head at row [param y].
func half_at(y: float) -> float:
	if y <= EYE:
		var k: float = clampf((EYE - y) / float(EYE - TOP), 0.0, 1.0)
		return half * pow(1.0 - pow(k, ROUND), 1.0 / ROUND)
	var t: float = (y - EYE) / float(chin - EYE)
	if t > 1.0:
		return 0.0
	if t < 0.62:
		return half * lerpf(1.0, _jaw.x, pow(t / 0.62, 2.0))
	if t < 0.86:
		return half * lerpf(_jaw.x, _jaw.y, pow((t - 0.62) / 0.24, 1.25))
	return half * lerpf(_jaw.y, _jaw.z, pow((t - 0.86) / 0.14, 1.6))


## Middle column of the head at row [param y]: the chin follows the turn of the face.
func middle_at(y: float) -> float:
	if y <= EYE - 8:
		return CX + 0.5
	return lerpf(CX + 0.5, CX - TURN, smoothstep(EYE - 8, chin - 4, y))


## True when the face covers ([param x], [param y]).
func has(x: int, y: int) -> bool:
	return y >= 0 and y < left.size() and x >= left[y] and x <= right[y]


func _build_rows() -> void:
	left.resize(PortraitCanvas.SIZE)
	right.resize(PortraitCanvas.SIZE)
	for y: int in PortraitCanvas.SIZE:
		left[y] = 1
		right[y] = 0
		if y < TOP or y > chin:
			continue
		var reach: float = half_at(y)
		left[y] = ceili(middle_at(y) - reach)
		right[y] = floori(middle_at(y) + reach)
