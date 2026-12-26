class_name RingKeyFace
extends RefCounted
## Draws a [RefKey] in the Ring overlay's looks (its [member RefKey.skin]): a bronze disc, a word
## with a line under the current one, or a bare sign on its holder's bronze capsule.
## Bible: docs/content/interface-reference.md section 11 (the Ring overlay)


## Draws [param key] in its skin.
static func draw(key: RefKey) -> void:
	match key.skin:
		RefKey.Finish.DISC:
			_draw_disc(key)
		RefKey.Finish.WORD:
			_draw_word(key)
		RefKey.Finish.BARE:
			_draw_bare(key)
		RefKey.Finish.SWITCH:
			_draw_switch(key)
		RefKey.Finish.PAPER:
			_draw_paper(key)
	if key.has_focus(true):
		RefPaint.outline(key, Rect2(Vector2.ZERO, key.size).grow(2.0), RefPaint.AMBER_HI, 2.0)


## Draws [param key] in [param state] as a bronze disc: lit while ACTIVE, dim when it can't be
## pressed; its count stands on a paper disc at the top right.
static func draw_icon_disc(key: IconKey, state: IconKey.KeyState) -> void:
	var r: float = minf(key.size.x, key.size.y) * 0.5
	var centre: Vector2 = key.size * 0.5
	var lit: bool = state == IconKey.KeyState.ACTIVE
	RingPaint.disc(key, centre, r, lit)
	var ink: Color = RefPaint.AMBER_HI if key.is_hovered() else RefPaint.TEXT
	if lit:
		ink = Color8(38, 24, 6)
	elif state != IconKey.KeyState.READY:
		ink = Color(RefPaint.TEXT, 0.35)
	var box: Vector2 = Vector2(r, r)
	RefIcons.draw(key, key.icon_id, Rect2(centre - box * 0.5, box), ink)
	if not key.badge_text.is_empty():
		var small: RefText = RefText.make(RefText.LABEL, 15, RefPaint.INK)
		var wide: float = maxf(22.0, small.width(key.badge_text) + 12.0)
		var plate: Rect2 = Rect2(key.size.x - 12.0, -10.0, wide, 21.0)
		key.draw_polygon(RefPaint.rounded(plate, 10.0), [RefPaint.PAPER])
		small.draw(key, plate.get_center() + Vector2(0, 1), key.badge_text, "mm")
	if key.has_focus(true):
		key.draw_arc(centre, r + 3.0, 0.0, TAU, 40, RefPaint.AMBER_HI, 2.5, true)


static func _is_current(key: RefKey) -> bool:
	return key.style in [RefPaint.KeyStyle.AMBER, RefPaint.KeyStyle.LIT] and not key.disabled


static func _ink(key: RefKey) -> Color:
	if key.disabled:
		return RefPaint.INK_OF[RefPaint.KeyStyle.OFF]
	if key.is_hovered():
		return RefPaint.AMBER_HI
	return RefPaint.TEXT


static func _draw_disc(key: RefKey) -> void:
	var r: float = minf(key.size.x, key.size.y) * 0.5
	var centre: Vector2 = Vector2(key.size.x * 0.5, r)
	var lit: bool = _is_current(key)
	RingPaint.disc(key, centre, r, lit)
	var ink: Color = Color8(38, 24, 6) if lit else _ink(key)
	var words: String = key.tr(key.label)
	if key.icon_id.is_empty():
		var px: int = mini(key.label_size, int(r * 0.9))
		var style: RefText = RefText.make(RefText.LABEL, px, ink)
		while style.size > 11 and style.width(words) > r * 1.6:
			style = RefText.make(RefText.LABEL, style.size - 1, ink)
		style.draw(key, centre + Vector2(0, 1), words, "mm")
		return
	var side: float = r * 0.95
	RefIcons.draw(
		key, key.icon_id, Rect2(centre - Vector2(side, side) * 0.5, Vector2(side, side)), ink
	)
	if not words.is_empty():
		var under: RefText = RefText.make(RefText.LABEL, key.label_size, _ink(key), 1.0)
		under.draw_soft(key, Vector2(centre.x, r * 2.0 + 13.0), words, "mm")


static func _draw_word(key: RefKey) -> void:
	var lit: bool = _is_current(key)
	var ink: Color = RefPaint.AMBER_HI if lit else _ink(key)
	if not lit and not key.is_hovered():
		ink = Color(ink, 0.72)
	var style: RefText = RefText.make(RefText.LABEL, key.label_size, ink, 1.0)
	var words: String = key.tr(key.label).capitalize()
	style.draw_soft(key, Vector2(0, key.size.y * 0.5 - 2.0), words, "lm")
	if lit:
		var line: Rect2 = Rect2(0, key.size.y - 5.0, style.width(words), 3)
		key.draw_rect(line, RefPaint.AMBER)


## A sliding switch on paper, green while on, with its words under it; only the words when the
## key can't be pressed.
static func _draw_switch(key: RefKey) -> void:
	var lit: bool = key.style == RefPaint.KeyStyle.LIT
	var ink: Color = Color8(46, 104, 48) if lit or key.disabled else Color8(110, 84, 50)
	var words: String = key.tr(key.label)
	var style: RefText = RefText.make(RefText.LABEL, key.label_size, ink)
	while style.size > 12 and style.width(words) > key.size.x:
		style = RefText.make(RefText.LABEL, style.size - 1, ink)
	if key.disabled:
		style.draw(key, key.size * 0.5, words, "mm")
		return
	var slot: Rect2 = Rect2(key.size.x * 0.5 - 23.0, 4, 46, 25)
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color8(70, 128, 62) if lit else Color8(140, 120, 88)
	track.set_corner_radius_all(13)
	track.border_color = Color(0, 0, 0, 0.35) if not key.is_hovered() else RefPaint.AMBER
	track.set_border_width_all(2)
	key.draw_style_box(track, slot)
	var knob: float = slot.end.x - 12.5 if lit else slot.position.x + 12.5
	key.draw_circle(
		Vector2(knob, slot.get_center().y), 9.0, Color8(240, 232, 208), true, -1.0, true
	)
	style.draw(key, Vector2(key.size.x * 0.5, 42), words, "mm")


## A key on a sheet of paper: filled amber for the main one, else a drawn edge; pale when it
## can't be pressed.
static func _draw_paper(key: RefKey) -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, key.size)
	var lit: bool = _is_current(key)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.set_corner_radius_all(8)
	box.set_border_width_all(2)
	box.bg_color = Color8(228, 146, 40) if lit else Color(1, 1, 1, 0.25)
	box.border_color = Color8(150, 88, 18) if lit else Color8(120, 106, 74)
	if key.disabled:
		box.bg_color = Color(0, 0, 0, 0.05)
		box.border_color = Color8(120, 106, 74, 90)
	elif key.is_hovered():
		box.bg_color = Color8(250, 178, 74) if lit else Color(1, 1, 1, 0.6)
	key.draw_style_box(box, rect)
	var words: String = RefText.sentence(key.tr(key.label))
	var ink: Color = Color(RefPaint.INK, 0.45 if key.disabled else 1.0)
	var style: RefText = RefText.make(RefText.LABEL, key.label_size, ink, 1.0)
	style = RefFit.shrunk(style, words, key.size.x - 20.0, 14)
	style.draw(key, rect.get_center() + Vector2(0, 1), words, "mm")


static func _draw_bare(key: RefKey) -> void:
	var lit: bool = _is_current(key)
	var ink: Color = RefPaint.AMBER_HI if lit else _ink(key)
	var centre: Vector2 = key.size * 0.5
	if lit:
		var pill: StyleBoxFlat = StyleBoxFlat.new()
		pill.bg_color = Color(RefPaint.AMBER, 0.26)
		pill.set_corner_radius_all(int(key.size.y * 0.5))
		key.draw_style_box(pill, Rect2(Vector2.ZERO, key.size))
	elif not key.is_hovered():
		ink = Color(ink, 0.7)
	if key.icon_id.is_empty():
		RefText.make(RefText.LABEL, 25, ink, 1.0).draw(
			key, centre + Vector2(0, 1), key.tr(key.label), "mm"
		)
		return
	RefIcons.draw(key, key.icon_id, Rect2(centre - Vector2(11, 11), Vector2(22, 22)), ink)
