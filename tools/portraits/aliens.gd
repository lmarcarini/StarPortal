extends Node
## Writes a sheet of the other peoples drawn by the generators (docs/content/portraits.md,
## "Other peoples"): a row for each people, two of each role and two more, at 3×.
## Run: godot --headless --path . res://tools/portraits/aliens.tscn -- [out.png] [first seed]
## [scale]
## Bible: docs/content/portraits.md

const COLUMNS: int = 6
const PAD: int = 12
const DEFAULT_PATH: String = "user://aliens_sheet.png"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var path: String = args[0] if args.size() > 0 else DEFAULT_PATH
	var first: int = int(args[1]) if args.size() > 1 else 1
	var scale: int = int(args[2]) if args.size() > 2 else 3
	var error: Error = sheet(first, scale).save_png(path)
	print("aliens: %s (%s)" % [path, error_string(error)])
	get_tree().quit(0 if error == OK else 1)


## The sheet, with seeds from [param first] on.
static func sheet(first: int, scale: int) -> Image:
	var cell: int = PortraitPainter.SIZE * scale
	var step: int = cell + PAD
	var peoples: Array[String] = AlienLook.ROLES.keys()
	var out := Image.create_empty(
		COLUMNS * step + PAD, peoples.size() * step + PAD, false, Image.FORMAT_RGB8
	)
	out.fill(Color.html("#0a0e16"))
	for row: int in peoples.size():
		var roles: Array = AlienLook.ROLES[peoples[row]]
		for i: int in COLUMNS:
			var role: String = str(roles[i % roles.size()])
			var record: Dictionary = AlienLook.roll(peoples[row], role, "sheet-%d" % (first + i))
			var portrait: Image = PortraitPainter.paint(record)
			portrait.resize(cell, cell, Image.INTERPOLATE_NEAREST)
			var at := Vector2i(PAD + i * step, PAD + row * step)
			out.blit_rect(portrait, Rect2i(0, 0, cell, cell), at)
	return out
