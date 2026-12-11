class_name Pattern
extends RefCounted
## What to make: a Product Template, construction method, cast-on count, chart,
## yarn per row (stripes) and stitch markers, plus everything derived from them.
##
## The chart is right side up: `chart[0]` is row 1 (the bottom row) and each
## row lists its cells by chart column, left to right as displayed. A cell is a
## StitchTypes id or NO_STITCH (a grey placeholder where decreases removed a
## stitch). Right-side rows are worked from the rightmost column; translating
## wrong-side rows happens in the Knitting Session, never here.

const NO_STITCH := &""
const DEFAULT_COLOUR := Color(0.85, 0.45, 0.4)

var name: String = ""
## A ProductTemplates id.
var template: StringName
var in_the_round: bool
var cast_on_count: int
var chart: Array[Array]
var yarn_weight: Yarn.Weight
## One colour per chart row; a stripe is a change of colour between rows.
var row_colours: Array[Color] = []
## Cast-on loop indices (in working order) that a stitch marker sits just before.
var stitch_markers: PackedInt32Array = PackedInt32Array()


func _init(p_template: StringName, p_in_the_round: bool, p_cast_on_count: int, p_chart: Array[Array],
		p_yarn_weight: Yarn.Weight) -> void:
	template = p_template
	in_the_round = p_in_the_round
	cast_on_count = p_cast_on_count
	chart = p_chart
	yarn_weight = p_yarn_weight
	for i: int in chart.size():
		row_colours.append(DEFAULT_COLOUR)


## An independent copy: editing either leaves the other as it was.
func copy() -> Pattern:
	var chart_copy: Array[Array] = []
	for cells: Array in chart:
		chart_copy.append(cells.duplicate())
	var result: Pattern = Pattern.new(template, in_the_round, cast_on_count, chart_copy, yarn_weight)
	result.name = name
	result.row_colours = row_colours.duplicate()
	result.stitch_markers = stitch_markers.duplicate()
	return result


## The pattern's name, or its Product Template's (e.g. "Scarf").
func title() -> String:
	return name if not name.is_empty() else String(template).capitalize()


## The yarn row `row` (1-based) is knitted in.
func yarn_for_row(row: int) -> Yarn:
	return Yarn.new(row_colours[row - 1], yarn_weight)


## The yarn colour of each round of the knitted fabric: round 0 (the cast-on) in
## row 1's yarn, then one per chart row.
func round_colours() -> PackedColorArray:
	var colours: PackedColorArray = PackedColorArray([row_colours[0]] if not row_colours.is_empty() else [DEFAULT_COLOUR])
	colours.append_array(PackedColorArray(row_colours))
	return colours


## Each distinct yarn the rows are knitted in, in the order they first appear.
func yarns() -> Array[Yarn]:
	var colours: Array[Color] = []
	for colour: Color in row_colours:
		if not colour in colours:
			colours.append(colour)
	var result: Array[Yarn] = []
	for colour: Color in colours:
		result.append(Yarn.new(colour, yarn_weight))
	return result


## Stitches on the needle after each row.
func row_stitch_counts() -> PackedInt32Array:
	var counts: PackedInt32Array = PackedInt32Array()
	for cells: Array in chart:
		counts.append(_loops(cells, false))
	return counts


## The first row that cannot be knitted, and why.
func check() -> PatternCheck:
	if chart.is_empty():
		return PatternCheck.new(0, "the chart has no rows")
	var row_word: String = "round" if in_the_round else "row"
	var available: int = cast_on_count
	for index: int in chart.size():
		var number: int = index + 1
		for cell: StringName in chart[index]:
			if cell != NO_STITCH and not StitchTypes.has(cell):
				return PatternCheck.new(number, "%s %d has an unknown stitch: %s" % [row_word, number, cell])
		var worked: int = _loops(chart[index], true)
		if worked != available:
			var source: String = ("the cast-on makes %d" % available if index == 0
				else "%s %d leaves %d" % [row_word, index, available])
			return PatternCheck.new(number, "%s %d works %d stitches, but %s" % [row_word, number, worked, source])
		available = _loops(chart[index], false)
	return PatternCheck.new()


## Finished width and height in cm from stitch counts and gauge. Width is the
## widest row (in the round: the circumference); height counts every chart row.
func finished_size_cm() -> Vector2:
	var widest: int = cast_on_count
	for count: int in row_stitch_counts():
		widest = maxi(widest, count)
	var gauge: Vector2 = Yarn.GAUGES[yarn_weight]
	return Vector2(widest / gauge.x, chart.size() / gauge.y) * 10.0


## Where the stitch markers sit in round `round_index` (1-based), as loops of the
## left needle worked before reaching each marker. Markers stay between the same
## loops, so decreases in earlier rounds move them closer to the round start.
## Markers are a knitting-in-the-round feature; flat rows are not reversed here.
func stitch_markers_in_round(round_index: int) -> PackedInt32Array:
	var markers: PackedInt32Array = stitch_markers.duplicate()
	for index: int in round_index - 1:
		var cells: Array[StringName] = right_side_working_order(index + 1)
		for m: int in markers.size():
			var consumed: int = 0
			var produced: int = 0
			for cell: StringName in cells:
				if consumed >= markers[m]:
					break
				var type: StitchType = StitchTypes.get_type(cell)
				consumed += type.loops_consumed
				produced += type.loops_produced
			markers[m] = produced
	return markers


## The chart column of the `cell`th cell worked in row `row` (1-based), counting
## worked cells as KnittingSession.current_cell() does: from the rightmost column
## on a right-side row, from the leftmost when `wrong_side`, "no stitch" cells
## left out. -1 if there is no such cell.
func chart_column(row: int, cell: int, wrong_side: bool) -> int:
	if row < 1 or row > chart.size() or cell < 0:
		return -1
	var columns: Array = chart[row - 1]
	var worked: int = 0
	for i: int in columns.size():
		var column: int = i if wrong_side else columns.size() - 1 - i
		if columns[column] == NO_STITCH:
			continue
		if worked == cell:
			return column
		worked += 1
	return -1


## Row `row` (1-based) as stitch type ids in right-side working order (rightmost
## column first), with "no stitch" cells left out.
func right_side_working_order(row: int) -> Array[StringName]:
	var cells: Array[StringName] = []
	var columns: Array = chart[row - 1]
	for column: int in range(columns.size() - 1, -1, -1):
		if columns[column] != NO_STITCH:
			cells.append(columns[column])
	return cells


func _loops(cells: Array, consumed: bool) -> int:
	var total: int = 0
	for cell: StringName in cells:
		if cell == NO_STITCH or not StitchTypes.has(cell):
			continue
		var type: StitchType = StitchTypes.get_type(cell)
		total += type.loops_consumed if consumed else type.loops_produced
	return total
