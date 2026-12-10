class_name GlyphDef
extends DefBase
## One of the 36 glyphs on a Ring. Glyph i stands for anchor i of a domain's anchor field;
## its artwork is a mark of the builders' alien script (a stroke and a small mark), made by
## tools/glyphs/make_glyphs.py.
## Bible: gate-and-address-spec.md#glyphs-and-the-hidden-address-math,
## technical-architecture.md#data-model

## Position on the Ring, 0..35; glyph i stands for anchor i.
@export var index: int
## Translation key of the program's nickname, e.g. &"GLYPH_HERON_NAME".
@export var name_key: StringName
## Translation key of the picture description, e.g. &"GLYPH_HERON_PICTURE".
@export var picture_key: StringName
## Stroke vertices and dots in a unit square (0..1), 3..64 points. A point that no line
## touches is drawn as a dot.
@export var points: PackedVector2Array
## Pairs of indices into [member points], each pair drawn as one stroke segment.
@export var lines: PackedInt32Array
