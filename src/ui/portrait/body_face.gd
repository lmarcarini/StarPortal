class_name BodyFace
extends RefCounted
## The head of the full-body sprite seen from the front: the portrait's own head
## (PortraitPainter.paint_head()), reduced to the body's scale, so the figure in the station is
## plainly the person of the portrait. Reduced once per person and kept for the next frames.
## Bible: docs/content/portraits.md ("Full body")

## Body pixels per portrait pixel.
const SHARE: float = 0.77
## Side of the reduced picture.
const SIZE: int = 74
## Where the skull's middle and the row of the eyes fall on the reduced picture.
const MIDDLE: int = 38
const EYE: int = 30
## Most heads kept; past this the oldest is dropped.
const LIMIT: int = 64

static var _kept: Dictionary[int, Array] = {}


## The head of [param record]: the hair behind it when [param behind], else the rest.
static func picture(record: Dictionary, behind: bool) -> Image:
	var key: int = JSON.stringify(record, "", true).hash()
	if not _kept.has(key):
		if _kept.size() >= LIMIT:
			_kept.erase(_kept.keys()[0])
		_kept[key] = [
			reduced(PortraitPainter.paint_head(record, false)),
			reduced(PortraitPainter.paint_head(record, true))
		]
	return _kept[key][1 if behind else 0]


## [param image] at SHARE of its size: every pixel is the mean of the figure's pixels under it,
## and is left clear where less than half of it is figure.
static func reduced(image: Image) -> Image:
	var out := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var used: Rect2i = image.get_used_rect()
	if not used.has_area():
		return out
	var from := Vector2i((Vector2(used.position) * SHARE).floor())
	var to := Vector2i((Vector2(used.end) * SHARE).ceil()).min(Vector2i(SIZE, SIZE))
	for y: int in range(from.y, to.y):
		for x: int in range(from.x, to.x):
			var colour: Color = _mean(image, Rect2(x / SHARE, y / SHARE, 1.0 / SHARE, 1.0 / SHARE))
			if colour.a >= 0.5:
				out.set_pixel(x, y, Color(colour, 1.0))
	return out


## The mean colour of the figure inside [param area]; alpha is the share of it covered.
static func _mean(image: Image, area: Rect2) -> Color:
	var sum := Vector3.ZERO
	var weight: float = 0.0
	for y: int in range(int(area.position.y), mini(image.get_height(), ceili(area.end.y))):
		var tall: float = minf(area.end.y, y + 1) - maxf(area.position.y, y)
		for x: int in range(int(area.position.x), mini(image.get_width(), ceili(area.end.x))):
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a == 0.0:
				continue
			var part: float = tall * (minf(area.end.x, x + 1) - maxf(area.position.x, x))
			sum += Vector3(pixel.r, pixel.g, pixel.b) * part
			weight += part
	if weight <= 0.0:
		return Color.TRANSPARENT
	sum /= weight
	return Color(sum.x, sum.y, sum.z, weight / area.get_area())
