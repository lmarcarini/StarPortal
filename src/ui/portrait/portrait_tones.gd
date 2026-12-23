class_name PortraitTones
extends RefCounted
## Eight-step colour tones for the sculpted portraits (docs/content/portraits.md, "Style"),
## from the darkest line (0) to the highlight (7); the material's own colour is step
## [constant MID]. Light on a form is a value from 0 to 1, and step_of() turns it into a
## step, so every surface is painted in flat bands of colour and never as a gradient. Skin
## shadows turn red and lose no warmth; cloth and hair shadows turn toward blue. Cached by
## colour.
## Bible: docs/content/portraits.md

const STEPS: int = 8
## Named steps, for lines and dots painted by hand; [constant MID] is the plain colour.
const OUTLINE: int = 1
const SHADOW: int = 3
const MID: int = 5
const LIGHT: int = 6
const HIGHLIGHT: int = 7
## Lightness factor, lightness added, hue shift and saturation factor of each skin step.
const _SKIN: Array[Vector4] = [
	Vector4(0.24, 0.02, -0.035, 0.55),
	Vector4(0.40, 0.02, -0.032, 0.60),
	Vector4(0.56, 0.02, -0.026, 0.62),
	Vector4(0.72, 0.015, -0.018, 0.68),
	Vector4(0.87, 0.01, -0.009, 0.82),
	Vector4(1.0, 0.0, 0.0, 0.95),
	Vector4(1.07, 0.02, 0.006, 1.0),
	Vector4(1.13, 0.06, 0.012, 1.0),
]
## The same for cloth and hair; the hue shift is a share of the way to blue.
const _CLOTH: Array[Vector4] = [
	Vector4(0.28, 0.0, 0.10, 0.9),
	Vector4(0.44, 0.0, 0.08, 0.95),
	Vector4(0.60, 0.0, 0.06, 1.0),
	Vector4(0.75, 0.0, 0.04, 1.0),
	Vector4(0.88, 0.0, 0.02, 1.0),
	Vector4(1.0, 0.01, 0.0, 1.0),
	Vector4(1.14, 0.035, 0.0, 0.92),
	Vector4(1.28, 0.075, 0.0, 0.8),
]
const _BLUE: float = 0.64
## Lightest a line may be, so pale skin and cloth keep a dark outline.
const _LINE_MAX_LIGHTNESS: float = 0.26

static var _cache: Dictionary[String, PackedColorArray] = {}


## The step that light [param value] (0..1) falls in.
static func step_of(value: float) -> int:
	return clampi(int(value * STEPS), 0, STEPS - 1)


## The eight skin tones of [param hex].
static func skin(hex: String) -> PackedColorArray:
	return _tones("skin/" + hex, hex, _SKIN, 1.0)


## The eight tones of [param hex] for cloth, metal and hair, with saturation scaled by
## [param sat].
static func cloth(hex: String, sat: float = 1.0) -> PackedColorArray:
	return _tones("cloth/%s/%s" % [hex, sat], hex, _CLOTH, sat)


## [param tones] mixed toward [param other] by [param share], step by step.
static func mixed(
	tones: PackedColorArray, other: PackedColorArray, share: float
) -> PackedColorArray:
	var out := PackedColorArray()
	for i: int in STEPS:
		out.append(tones[i].lerp(other[i], share))
	return out


static func _tones(key: String, hex: String, steps: Array[Vector4], sat: float) -> PackedColorArray:
	if _cache.has(key):
		return _cache[key]
	var hls: Vector3 = PortraitRamp.rgb_to_hls(Color.html(hex))
	var out := PackedColorArray()
	for step: Vector4 in steps:
		var hue: float = hls.x + step.z
		if steps == _CLOTH:
			hue = _toward_blue(hls.x, step.z)
		var light: float = clampf(hls.y * step.x + step.y, 0.02, 0.95)
		if steps == _SKIN and out.size() > SHADOW:
			# Dark skin gets a little more light, so the features read at small sizes.
			light += maxf(0.0, 0.5 - hls.y) * 0.2
		if out.size() <= OUTLINE:
			light = minf(light, _LINE_MAX_LIGHTNESS)
		var saturation: float = clampf(hls.z * step.w * sat, 0.0, 1.0)
		var tone: Color = PortraitRamp.hls_to_rgb(Vector3(fposmod(hue, 1.0), light, saturation))
		# Whole 8-bit values, so a tone read back from an image is the same colour.
		out.append(Color8(tone.r8, tone.g8, tone.b8))
	_cache[key] = out
	return out


## [param hue] moved [param share] of the way to blue, round the wheel through red for warm
## hues (so blond and khaki shade to brown, never to green).
static func _toward_blue(hue: float, share: float) -> float:
	var target: float = _BLUE if hue > 0.17 else _BLUE - 1.0
	return lerpf(hue, target, share)
