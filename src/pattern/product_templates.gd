class_name ProductTemplates
extends RefCounted
## Starting points for a pattern. Each template fixes the construction method
## and supplies an editable starting chart, sized for worsted yarn.

const DISHCLOTH := &"dishcloth"
const SCARF := &"scarf"
const BEANIE := &"beanie"

const K := StitchTypes.KNIT
const P := StitchTypes.PURL
const NONE := Pattern.NO_STITCH
const BEANIE_SECTIONS := 8


static func ids() -> Array[StringName]:
	return [DISHCLOTH, SCARF, BEANIE]


static func create(id: StringName) -> Pattern:
	match id:
		DISHCLOTH:
			return _dishcloth()
		SCARF:
			return _scarf()
		BEANIE:
			return _beanie()
	assert(false, "unknown product template: %s" % id)
	return null


## Garter square: knit every row (wrong-side rows charted as purl bumps).
static func _dishcloth() -> Pattern:
	var width: int = 30
	var chart: Array[Array] = []
	for row: int in 40:
		chart.append(_repeat([P if row % 2 == 1 else K], width))
	return Pattern.new(DISHCLOTH, false, width, chart, Yarn.Weight.WORSTED)


## k2, p2 ribbing with two knit columns at each edge, so both sides read the same.
static func _scarf() -> Pattern:
	var columns: Array[StringName] = [K, K]
	columns.append_array(_repeat([P, P, K, K], 7))
	var chart: Array[Array] = []
	for row: int in 240:
		chart.append(columns.duplicate())
	return Pattern.new(SCARF, false, columns.size(), chart, Yarn.Weight.WORSTED)


## 88 stitches: k2, p2 rib brim, stockinette body, then a crown decreasing in
## eight sections every other round. Markers sit at the start of each section
## (the first at the start of the round).
static func _beanie() -> Pattern:
	var section: int = 11
	var width: int = section * BEANIE_SECTIONS
	var chart: Array[Array] = []
	for round_index: int in 8:
		chart.append(_repeat([P, P, K, K], width / 4))
	for round_index: int in 32:
		chart.append(_repeat([K], width))
	var stitches: int = section
	while stitches > 2:
		var decrease: Array[StringName] = _repeat([K], stitches - 2)
		decrease.append(StitchTypes.K2TOG)
		chart.append(_crown_round(section, decrease))
		stitches -= 1
		chart.append(_crown_round(section, _repeat([K], stitches)))
	chart.append(_crown_round(section, _repeat([StitchTypes.K2TOG], 1)))
	# The last 8 stitches pair up across sections into 4.
	var last: Array[StringName] = []
	for pair: int in BEANIE_SECTIONS / 2:
		last.append_array(_repeat([NONE], section - 1))
		last.append(StitchTypes.K2TOG)
		last.append_array(_repeat([NONE], section))
	chart.append(last)
	var pattern: Pattern = Pattern.new(BEANIE, true, width, chart, Yarn.Weight.WORSTED)
	for i: int in BEANIE_SECTIONS:
		pattern.stitch_markers.append(i * section)
	return pattern


## One crown round: every section worked as `cells` (in working order), padded
## with "no stitch" cells to the section's full width, as chart columns.
static func _crown_round(section: int, cells: Array[StringName]) -> Array[StringName]:
	var working: Array[StringName] = []
	for i: int in BEANIE_SECTIONS:
		working.append_array(cells)
		working.append_array(_repeat([NONE], section - cells.size()))
	working.reverse()
	return working


static func _repeat(cells: Array[StringName], times: int) -> Array[StringName]:
	var result: Array[StringName] = []
	for i: int in times:
		result.append_array(cells)
	return result
