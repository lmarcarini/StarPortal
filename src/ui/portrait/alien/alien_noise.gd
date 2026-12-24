class_name AlienNoise
extends RefCounted
## Smooth noise for hides, bark and cloth, from a table of the portrait's own seeded numbers.
## Bible: docs/content/portraits.md ("Other peoples")

const SIZE: int = 251

var _table := PackedFloat32Array()


func _init(rng: RandomNumberGenerator) -> void:
	for i: int in SIZE:
		_table.append(rng.randf())


## Smooth noise along a line, 0..1; it changes about once per unit of [param at].
func line(at: float) -> float:
	var cell: float = floorf(at)
	var k: float = smoothstep(0.0, 1.0, at - cell)
	return lerpf(_value(int(cell)), _value(int(cell) + 1), k)


## Smooth noise over a surface, 0..1.
func surface(x: float, y: float) -> float:
	var row: float = floorf(y)
	var k: float = smoothstep(0.0, 1.0, y - row)
	return lerpf(line(x + row * 37.0), line(x + (row + 1.0) * 37.0), k)


## The table's number for [param index], always the same one.
func _value(index: int) -> float:
	return _table[posmod(index, SIZE)]
