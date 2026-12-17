class_name DeskPaint
extends RefCounted
## The Office desk's materials (owner, 2026-12-16): the textures the owner supplied, tiled and
## tinted, so paper, leather, wood and metal are never flat colour, plus the shadow every
## object casts on the desk. Pure drawing helpers on any CanvasItem.
## Bible: docs/content/interface-reference.md section 10 (the Office desk)

## Desk top.
const WOOD: Texture2D = preload("res://art/ui/desk/Wood027_Color.jpg")
## Blotter.
const LEATHER: Texture2D = preload("res://art/ui/desk/Leather030_Color.jpg")
## Paper and manila grain.
const PAPER: Texture2D = preload("res://art/ui/desk/Paper006_Color.jpg")
## Cabinet drawer faces.
const DRAWER: Texture2D = preload("res://art/ui/desk/Metal054A_Color.jpg")
## Cabinet body.
const CABINET: Texture2D = preload("res://art/ui/desk/Metal024_Color.jpg")
## Request board.
const CORK: Texture2D = preload("res://art/ui/desk/Cork004_Color.jpg")
## Folder tabs.
const PLASTIC: Texture2D = preload("res://art/ui/desk/Plastic007_Color.jpg")

## Paper colours.
const SHEET: Color = Color8(233, 228, 210)
const MANILA: Color = Color8(214, 186, 134)
const INK: Color = Color8(38, 36, 30)
const INK_DIM: Color = Color8(104, 98, 84)
const INK_RED: Color = Color8(170, 42, 30)
const INK_GREEN: Color = Color8(40, 120, 60)


## [param texture] tiled over [param rect], tinted [param tint].
static func tiled(item: CanvasItem, rect: Rect2, texture: Texture2D, tint: Color) -> void:
	item.draw_texture_rect(texture, rect, true, tint)


## A sheet of paper over [param rect] in [param color], with its grain and a soft shadow.
static func sheet(item: CanvasItem, rect: Rect2, color: Color = SHEET) -> void:
	shadow(item, rect)
	item.draw_rect(rect, color)
	item.draw_texture_rect(PAPER, rect, true, Color(1, 1, 1, 0.35))
	item.draw_rect(rect, Color(0, 0, 0, 0.18), false, 1.0)


## The soft shadow an object of [param rect] casts down and right on the desk.
static func shadow(item: CanvasItem, rect: Rect2) -> void:
	for i: int in 3:
		var grow: float = 2.0 + i * 3.0
		var ghost: Rect2 = Rect2(rect.position + Vector2(4, 6), rect.size).grow(grow)
		item.draw_rect(ghost, Color(0, 0, 0, 0.10))


## A folded bottom-right corner on a sheet of [param rect], [param fold] px.
static func folded_corner(item: CanvasItem, rect: Rect2, fold: float) -> void:
	var c: Vector2 = rect.end
	item.draw_colored_polygon([c - Vector2(fold, 0), c - Vector2(0, fold), c], Color8(60, 42, 26))
	item.draw_colored_polygon(
		[c - Vector2(fold, 0), c - Vector2(0, fold), c - Vector2(fold, fold)], Color8(206, 200, 182)
	)
