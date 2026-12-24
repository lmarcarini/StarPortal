class_name PortraitPainter
extends RefCounted
## Paints the 96×96 staff portrait of an appearance record (docs/content/portraits.md):
## pixel art from lit forms, in flat bands of colour, light from the upper left on a smooth
## navy background. Layers, back to front: hair behind, neck, uniform, ears, head, face, hair
## in front, accessory, contour. The same record always gives the same pixels. UI side only:
## the simulation keeps the record, never the image.
## Bible: docs/content/portraits.md

## Portrait side, in pixels.
const SIZE: int = PortraitCanvas.SIZE


## The portrait of [param record] (an AppearanceRules record) as an RGB8 image.
static func paint(record: Dictionary) -> Image:
	return _painted(record).image


## The same portrait on a transparent ground, for a caller with a place behind them. With
## [param in_shadow] only the outline can be made out (PortraitShadow).
static func paint_figure(record: Dictionary, in_shadow: bool = false) -> Image:
	var figure: Image = _painted(record).cut_out()
	if in_shadow:
		PortraitShadow.apply(figure)
	return figure


## Only the head of [param record], on a transparent ground, for the body sprite (BodyFace):
## the hair behind it when [param behind], else the head, face, hair and accessory.
static func paint_head(record: Dictionary, behind: bool) -> Image:
	var canvas := PortraitCanvas.new(record)
	var hair := PortraitHair.new(canvas)
	if behind:
		hair.draw_back()
		return canvas.cut_out()
	PortraitSkull.draw(canvas)
	PortraitPartsFace.draw(canvas)
	hair.draw_front()
	PortraitPartsFace.draw_accessory(canvas)
	return canvas.cut_out()


## The canvas with every layer of [param record] painted and closed.
static func _painted(record: Dictionary) -> PortraitCanvas:
	var canvas := PortraitCanvas.new(record)
	var hair := PortraitHair.new(canvas)
	hair.draw_back()
	PortraitTorso.draw_neck(canvas)
	PortraitPartsOutfit.draw(canvas)
	PortraitSkull.draw(canvas)
	PortraitPartsFace.draw(canvas)
	hair.draw_front()
	PortraitPartsFace.draw_accessory(canvas)
	canvas.finish()
	return canvas
