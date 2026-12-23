class_name PortraitHairStyle
extends RefCounted
## The shape of each hair style on the portrait, as numbers: how far the hair stands off the
## skull, where the hairline runs, where it is parted and how loose its locks are.
## PortraitHair paints whatever is described here.
## Bible: docs/content/portraits.md ("The appearance record")

## Hair above the skull and beside it, in pixels.
var top: float = 4.0
var side: float = 1.5
## Row of the hairline over the forehead, and row the sideburns end.
var line: float = 25.0
var burn: int = 43
## Column of the parting, from the middle of the face, and the rows the fringe falls away
## from it on each side.
var part: float = 6.0
var sweep: float = 0.0
## Unevenness of the outline and of the hairline, in pixels.
var loose: float = 1.0
## Strength of the strands, and strands across the head.
var strand: float = 0.26
var count: float = 26.0
## Row the hair beside the face reaches; 0 when it ends at the sideburns.
var fall: int = 0
## Clipped sides that show the skin.
var faded: bool = false


## The style named [param style] for a [param female] head.
static func of(style: String, female: bool) -> PortraitHairStyle:
	var out := PortraitHairStyle.new()
	match style:
		"military":
			out._set_cut(Vector3(2.6, 0.6, 24.0), Vector3(0.6, 0.2, 40.0))
			out.faded = true
		"buzz":
			out._set_cut(Vector3(1.0, 0.3, 23.0), Vector3(0.3, 0.14, 42.0))
			out.faded = true
		"messy":
			out._set_cut(Vector3(6.0, 2.6, 25.5), Vector3(3.6, 0.34, 45.0))
			out.sweep = 3.0
			out.part = 3.0
			out.count = 17.0
		"receding":
			out._set_cut(Vector3(2.4, 1.0, 21.5), Vector3(0.3, 0.24, 43.0))
			out.part = 0.0
		"long":
			out._set_cut(Vector3(4.0, 3.0, 22.0), Vector3(0.9, 0.28, 60.0))
			out.sweep = 7.0
			out.part = 4.0
			out.fall = 86
		"ponytail", "bun":
			out._set_cut(Vector3(3.2, 0.9, 23.5), Vector3(0.5, 0.24, 44.0))
			out.part = 3.0
		"curly":
			out._set_cut(Vector3(6.0, 4.0, 24.0), Vector3(1.0, 0.2, 47.0))
		_:
			out._set_cut(Vector3(5.0, 1.8, 24.0), Vector3(1.0, 0.26, 44.0))
			out.sweep = 5.0
			out.part = 9.0
	if female and out.fall == 0:
		out.burn -= 2
	return out


## [param shape]: top, side, hairline row. [param finish]: looseness, strand strength,
## sideburn row.
func _set_cut(shape: Vector3, finish: Vector3) -> void:
	top = shape.x
	side = shape.y
	line = shape.z
	loose = finish.x
	strand = finish.y
	burn = int(finish.z)
