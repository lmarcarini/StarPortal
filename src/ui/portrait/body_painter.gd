class_name BodyPainter
extends RefCounted
## Paints the 128×256 full-body sprite of an appearance record (docs/content/portraits.md,
## "Full body"), one frame at a time from the pose table (BodyFrames), on a transparent
## background. Same skin, hair, uniform variant and accessories as the portrait; the build
## (slim, average, broad) and height come from the record's "build" and "height" (M8-05), so
## the same record always gives the same pixels. Feet stand on BASELINE in every frame. The
## figure's measures and shapes (BodyShape) are in units of BodyShape.SCALE pixels; dots,
## lines and tints are in pixels, for the details. An instance is the canvas of one frame: the
## pixels, the person's colours and measures, and the shading the parts draw with.
## Bible: docs/content/portraits.md

## Sprite size, in pixels.
const W: int = BodyShape.W
const H: int = BodyShape.H
## Pixels per unit.
const SCALE: int = BodyShape.SCALE
## Centre column in units, and the pixel just right of the sprite's centre line.
const CX: int = 32
const MIDDLE: int = 65
## Unit row the boots stand on, and the lowest row of pixels of every frame.
const FLOOR: int = 123
const BASELINE: int = FLOOR * SCALE + 1
## Shoulder half-width of each build in units (women 2 narrower).
const BUILDS: Array[int] = [13, 15, 17]
## Lightness of each hair strand, column by column.
const _STRANDS: Array[float] = [
	0.6, 0.8, 0.3, 0.1, 0.5, 0.9, 1.0, 0.6, 0.2, 0.4, 0.8, 0.5, 0.0, 0.3, 0.7, 0.9, 0.4
]
## Outline colour of drawn features (eyes, glasses).
const INK := Color8(30, 26, 24)

## The light across a rounded row, by its width in pixels.
static var _across: Dictionary[int, PackedFloat32Array] = {}

## The finished picture (finish()).
var image: Image = null
## The appearance record painted.
var record: Dictionary = {}
var female: bool = false
## "front", "back" or "side".
var direction: String = "front"
## The frame drawn (BodyFrames.frame()).
var pose: Dictionary = {}
## Shoulder half-width, hip half-width, torso half-depth (side), leg spacing, in units.
var shoulder: int = 15
var hip: int = 11
var depth: int = 8
var leg: int = 3
## Units the upper body sits below the tallest height (HEIGHT_MAX - "height"), plus the bob.
var drop: int = 0
var up: int = 0
## Columns the hair strands shift every four rows (curls).
var strand_slant: int = 0
## Light added to everything shaded() paints, for parts turned from the light.
var light: float = 0.0
## A ball (middle and radius in units) that lights what shaded() paints next; none when z is 0.
var dome := Vector3.ZERO
var skin: PackedColorArray = PackedColorArray()
var hair: PackedColorArray = PackedColorArray()

## Torso and sleeves as one form (join()), and the pixel rows between which they part.
var _yoke: BodyShape = null
var _parting := Vector2i.ZERO
## Every pixel as RGBA bytes in one whole number, and which are painted.
var _pixels := PackedInt32Array()
var _cover := BodyShape.new()


## A clear canvas for [param look] seen from [param view] in [param frame_data].
func _init(look: Dictionary, view: String, frame_data: Dictionary) -> void:
	record = look
	direction = view
	pose = frame_data
	female = str(look.get("sex", "")) == "female"
	var build: int = maxi(0, AppearanceRules.BUILDS.find(str(look.get("build", "average"))))
	shoulder = BUILDS[build] - (2 if female else 0)
	hip = shoulder - (1 if female else 3)
	depth = 8 + build
	var saved_height: Variant = look.get("height", 0)
	var height: int = saved_height if saved_height is int else 0
	drop = (
		AppearanceRules.HEIGHT_MAX
		- clampi(height, AppearanceRules.HEIGHT_MIN, AppearanceRules.HEIGHT_MAX)
	)
	var bob: int = frame_data.get("bob", 0)
	up = drop + bob
	match str(frame_data.get("legs", "stand")):
		"chair":
			up = BodyPartsSeated.CHAIR_DROP + bob
		"floor":
			up = BodyPartsSeated.FLOOR_DROP + bob
	skin = PortraitTones.skin(_pick(PortraitRamp.SKINS, look.get("skin", 0)))
	hair = PortraitTones.cloth(PortraitRamp.hair_hex(look))
	_pixels.resize(W * H)


## Frame [param index] of [param pose_name] of [param record] seen from [param view].
static func paint(record: Dictionary, pose_name: String, view: String, index: int) -> Image:
	var canvas := BodyPainter.new(record, view, BodyFrames.frame(pose_name, index))
	BodyParts.draw(canvas)
	canvas.finish()
	return canvas.image


## Every animation of the pose table for [param record], named "<pose>_<direction>".
static func sprite_frames(record: Dictionary) -> SpriteFrames:
	var frames: SpriteFrames = empty_frames()
	for pose_name: String in BodyFrames.poses():
		for view: String in BodyFrames.DIRECTIONS:
			add_animation(frames, record, pose_name, view)
	return frames


## SpriteFrames with no animation yet, for add_animation().
static func empty_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	return frames


## Draws [param pose_name] seen from [param view] into [param frames], looping, at the pose's
## speed. Side frames face right; play them with flip_h for the left. The textures have mipmaps,
## so a figure far from the camera does not flicker.
static func add_animation(
	frames: SpriteFrames, record: Dictionary, pose_name: String, view: String
) -> void:
	var anim := StringName(BodyFrames.animation(pose_name, view))
	frames.add_animation(anim)
	frames.set_animation_loop(anim, true)
	frames.set_animation_speed(anim, BodyFrames.fps(pose_name))
	for i: int in BodyFrames.frame_count(pose_name):
		var picture: Image = paint(record, pose_name, view, i)
		picture.generate_mipmaps()
		frames.add_frame(anim, ImageTexture.create_from_image(picture))


## The record's string value for [param key].
func trait_of(key: String) -> String:
	return str(record.get(key, ""))


## The frame's whole-number value for [param key].
func value(key: String) -> int:
	var number: int = pose.get(key, 0)
	return number


## Screen side (-1 left, 1 right) of the person's [param limb] ("l" or "r") from the front or
## back. From the side the person's left faces the viewer.
func screen_side(limb: String) -> int:
	var left: int = 1 if direction == "front" else -1
	return left if limb == "l" else -left


## The pixel column [param k] pixels out from the centre line on side [param s] (1 is the
## first column beside the line).
static func column(s: int, k: int) -> int:
	return MIDDLE - 1 + k if s > 0 else MIDDLE - k


## Paints [param shape] in [param tones] (PortraitTones) as a rounded form: every row is lit
## like a cylinder from the upper left, tops catch the light, the underside is dark, and the
## shape throws a thin shadow on what is already painted round it. [param grain] adds upright
## strands (hair).
func shaded(shape: BodyShape, tones: PackedColorArray, grain: float = 0.0) -> void:
	_shade(shape, tones, grain, false)


## Sets the form that shaded_joined() lights: [param form] is the torso with its sleeves, one
## surface above pixel row [param rows].x and separate parts below row [param rows].y.
func join(form: BodyShape, rows: Vector2i) -> void:
	_yoke = form
	_parting = rows


## As shaded(), for the torso and sleeves: at the shoulders they take the light of the whole
## form, with no line or shadow between them, and lower down each becomes its own.
func shaded_joined(shape: BodyShape, tones: PackedColorArray) -> void:
	_shade(shape, tones, 0.0, _yoke != null)


func _shade(shape: BodyShape, tones: PackedColorArray, grain: float, joined: bool) -> void:
	var inks := PackedInt32Array()
	for tone: Color in tones:
		inks.append(tone.to_abgr32())
	for y: int in range(shape.top, shape.bottom + 1):
		var runs: PackedInt32Array = shape.runs(y)
		if runs.is_empty():
			continue
		var apart: float = smoothstep(_parting.x, _parting.y, y) if joined else 1.0
		var edge := PackedFloat32Array()
		edge.resize(W)
		_add_edges(edge, shape, y, apart)
		if apart < 1.0:
			_add_edges(edge, _yoke, y, 1.0 - apart)
			_add_whole_light(edge, runs, y, 1.0 - apart)
		if dome.z > 0.0:
			_add_dome_light(edge, runs, y)
		if grain > 0.0:
			_add_strands(edge, runs, y, grain)
		for i: int in range(0, runs.size(), 2):
			_shade_run(Vector3i(runs[i], runs[i + 1], y), edge, inks, apart)
		if y + 1 < H:
			for x: int in shape.open_columns(y, 1):
				_cast(x, y + 1, 0.30 * apart)
				_cast(x, y + 2, 0.18 * apart)
	_cover.add(shape)


## Lights [param runs] as the surface of the dome instead of as a rounded row.
func _add_dome_light(edge: PackedFloat32Array, runs: PackedInt32Array, y: int) -> void:
	var middle: Vector3 = dome * SCALE
	var ny: float = clampf((y - middle.y) / middle.z, -1.0, 1.0) * 0.9
	var towards: Vector3 = PortraitRelief.LIGHT
	for i: int in range(0, runs.size(), 2):
		var own: PackedFloat32Array = _light_of(runs[i + 1] - runs[i] + 1)
		for x: int in range(runs[i], runs[i + 1] + 1):
			var nx: float = clampf((x - middle.x) / middle.z, -1.0, 1.0) * 0.9
			var nz: float = sqrt(maxf(0.04, 1.0 - nx * nx - ny * ny))
			var facing: float = nx * towards.x + ny * towards.y + nz * towards.z
			edge[x] += 0.17 + 0.60 * maxf(0.0, facing) - own[x - runs[i]]


## Tops of [param shape] on row [param y] catch the light and undersides lose it.
static func _add_edges(edge: PackedFloat32Array, shape: BodyShape, y: int, share: float) -> void:
	for x: int in shape.open_columns(y, -3):
		edge[x] += 0.09 * share
	for x: int in shape.open_columns(y, 2):
		edge[x] -= 0.15 * share


## Moves the light of [param runs] toward the light of the whole form by [param share].
func _add_whole_light(
	edge: PackedFloat32Array, runs: PackedInt32Array, y: int, share: float
) -> void:
	var whole: PackedInt32Array = _yoke.runs(y)
	for i: int in range(0, runs.size(), 2):
		var own: PackedFloat32Array = _light_of(runs[i + 1] - runs[i] + 1)
		for k: int in range(0, whole.size(), 2):
			if runs[i] < whole[k] or runs[i + 1] > whole[k + 1]:
				continue
			var form: PackedFloat32Array = _light_of(whole[k + 1] - whole[k] + 1)
			for x: int in range(runs[i], runs[i + 1] + 1):
				edge[x] += (form[x - whole[k]] - own[x - runs[i]] - light) * share


## Shades columns [param run].x to [param run].y of row [param run].z.
## [param apart] is the strength of the shadow it throws beside it.
func _shade_run(
	run: Vector3i, edge: PackedFloat32Array, inks: PackedInt32Array, apart: float
) -> void:
	var width: int = run.y - run.x + 1
	var across: PackedFloat32Array = _light_of(width)
	var row: int = run.z * W
	for i: int in width:
		var x: int = run.x + i
		var step: int = int((across[i] + edge[x] + light) * PortraitTones.STEPS)
		_pixels[row + x] = inks[clampi(step, 0, PortraitTones.STEPS - 1)]
	for k: int in [1, 2]:
		_cast(run.x - k, run.z, 0.24 / k * apart)
		_cast(run.y + k, run.z, 0.38 / k * apart)


## The light across a rounded row [param width] pixels wide.
static func _light_of(width: int) -> PackedFloat32Array:
	if _across.has(width):
		return _across[width]
	var out := PackedFloat32Array()
	var middle: float = (width - 1) * 0.5
	for i: int in width:
		var nx: float = (i - middle) / (middle + 2.0) * 0.9
		var value: float = 0.21 + 0.68 * (sqrt(1.0 - nx * nx) * 0.69 - nx * 0.5)
		out.append(value - (0.10 if i >= width - 2 and width > 6 else 0.0))
	_across[width] = out
	return out


func _add_strands(edge: PackedFloat32Array, runs: PackedInt32Array, y: int, grain: float) -> void:
	var shift: int = (y >> 2) * strand_slant
	for i: int in range(0, runs.size(), 2):
		for x: int in range(runs[i], runs[i + 1] + 1):
			edge[x] += (_STRANDS[(x + shift) % _STRANDS.size()] - 0.5) * grain


## Darkens the pixel ([param x], [param y]) by [param share] when something is painted there.
func _cast(x: int, y: int, share: float) -> void:
	if x < 0 or x >= W or y >= H:
		return
	var ink: int = _pixels[y * W + x]
	if ink != 0:
		_pixels[y * W + x] = _darker(ink, share)


static func _darker(ink: int, share: float) -> int:
	var keep: int = int((1.0 - share) * 256.0)
	var red: int = ((ink & 0xFF) * keep) >> 8
	var green: int = (((ink >> 8) & 0xFF) * keep) >> 8
	var blue: int = (((ink >> 16) & 0xFF) * keep) >> 8
	return red | green << 8 | blue << 16 | 0xFF << 24


## Draws the contour, as strong as the portrait's and only round the whole figure, and makes the
## image.
func finish() -> void:
	for y: int in range(_cover.top, _cover.bottom + 1):
		var runs: PackedInt32Array = _cover.runs(y)
		for i: int in range(0, runs.size(), 2):
			_pixels[y * W + runs[i]] = _darker(_pixels[y * W + runs[i]], 0.45)
			_pixels[y * W + runs[i + 1]] = _darker(_pixels[y * W + runs[i + 1]], 0.45)
		for x: int in _cover.open_columns(y, -1):
			_pixels[y * W + x] = _darker(_pixels[y * W + x], 0.35)
		for x: int in _cover.open_columns(y, 1):
			_pixels[y * W + x] = _darker(_pixels[y * W + x], 0.45)
	image = Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, _pixels.to_byte_array())


## Paints every pixel of [param shape] [param colour].
func fill(shape: BodyShape, colour: Color) -> void:
	var ink: int = colour.to_abgr32()
	for y: int in range(shape.top, shape.bottom + 1):
		var runs: PackedInt32Array = shape.runs(y)
		for i: int in range(0, runs.size(), 2):
			for x: int in range(runs[i], runs[i + 1] + 1):
				_pixels[y * W + x] = ink
	_cover.add(shape)


## Copies the painted pixels of [param picture] with its corner at [param at].
func stamp(picture: Image, at: Vector2i) -> void:
	var used: Rect2i = picture.get_used_rect()
	for y: int in range(maxi(used.position.y, -at.y), mini(used.end.y, H - at.y)):
		for x: int in range(used.position.x, used.end.x):
			var colour: Color = picture.get_pixel(x, y)
			if colour.a > 0.0:
				_pixels[(y + at.y) * W + x + at.x] = colour.to_abgr32()
				_cover.set_span(y + at.y, x + at.x, x + at.x)


## Mixes the pixel ([param x], [param y]) toward [param colour] when something is painted there.
func tint(x: int, y: int, colour: Color, share: float) -> void:
	if x < 0 or y < 0 or x >= W or y >= H or _pixels[y * W + x] == 0:
		return
	var ink: int = _pixels[y * W + x]
	var under := Color8(ink & 0xFF, (ink >> 8) & 0xFF, (ink >> 16) & 0xFF)
	_pixels[y * W + x] = under.lerp(colour, share).to_abgr32()


## Paints the pixel ([param x], [param y]) where the figure already is.
func dot(x: int, y: int, colour: Color) -> void:
	if x >= 0 and y >= 0 and x < W and y < H and _pixels[y * W + x] != 0:
		_pixels[y * W + x] = colour.to_abgr32()


## Paints pixel column [param x] from row [param y0] to [param y1].
func vline(x: int, y0: int, y1: int, colour: Color) -> void:
	for y: int in range(y0, y1 + 1):
		dot(x, y, colour)


## Paints pixel row [param y] from column [param x0] to [param x1].
func hline(x0: int, x1: int, y: int, colour: Color) -> void:
	for x: int in range(mini(x0, x1), maxi(x0, x1) + 1):
		dot(x, y, colour)


static func _pick(palette: Array[String], index: Variant) -> String:
	var i: int = 0
	if index is int or index is float:
		var number: float = index
		i = int(number)
	return palette[clampi(i, 0, palette.size() - 1)]
