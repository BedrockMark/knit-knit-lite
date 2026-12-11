class_name ChartSymbols
extends RefCounted
## Standard knitting chart symbols, as seen from the right side: blank for knit,
## a dot for purl, slanted lines for decreases, a circle for a yarn over; other
## stitch types show their abbreviation. Shared by every chart on screen.

const INK := Color(0.22, 0.17, 0.14)
const NO_STITCH_COLOUR := Color(0.62, 0.6, 0.58)
const LINE_COLOUR := Color(0.45, 0.38, 0.33, 0.6)


## Draws one chart cell into `rect` on `canvas`: grey for "no stitch", otherwise
## `background` with the stitch's symbol; outlined.
static func draw_cell(canvas: CanvasItem, cell: StringName, rect: Rect2, background: Color, font: Font) -> void:
	canvas.draw_rect(rect, NO_STITCH_COLOUR if cell == Pattern.NO_STITCH else background)
	draw(canvas, cell, rect, font)
	canvas.draw_rect(rect, LINE_COLOUR, false, 1.0)


## Draws `cell`'s symbol into `rect` on `canvas` (nothing for "no stitch").
static func draw(canvas: CanvasItem, cell: StringName, rect: Rect2, font: Font) -> void:
	var size: float = rect.size.x
	var inset: Rect2 = rect.grow(-size * 0.22)
	var dot: bool = false
	match cell:
		Pattern.NO_STITCH, StitchTypes.KNIT:
			pass
		StitchTypes.PURL:
			dot = true
		StitchTypes.K2TOG, StitchTypes.P2TOG:
			canvas.draw_line(Vector2(inset.position.x, inset.end.y), Vector2(inset.end.x, inset.position.y), INK, 1.5)
			dot = cell == StitchTypes.P2TOG
		StitchTypes.SSK, StitchTypes.SSP:
			canvas.draw_line(inset.position, inset.end, INK, 1.5)
			dot = cell == StitchTypes.SSP
		StitchTypes.YO:
			canvas.draw_arc(rect.get_center(), size * 0.28, 0.0, TAU, 16, INK, 1.5)
		_:
			var text: String = StitchTypes.get_type(cell).abbreviation if StitchTypes.has(cell) else "?"
			canvas.draw_string(font, Vector2(rect.position.x, rect.position.y + size * 0.7), text,
				HORIZONTAL_ALIGNMENT_CENTER, size, int(size * 0.44), INK)
	if dot:
		var offset: Vector2 = Vector2.ZERO if cell == StitchTypes.PURL else Vector2(0.0, size * 0.17)
		canvas.draw_circle(rect.get_center() + offset, size * 0.14, INK)
