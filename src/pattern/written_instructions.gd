class_name WrittenInstructions
extends RefCounted
## Generates a pattern's Written Instructions from its chart: one line per row
## (or per run of identical rows), in standard abbreviations, with run-length
## phrasing ("k to end", "*k2, p2; rep from * to end", "k1, *yo, k2tog; rep from *
## to last st, k1"). Rows are written as the physical actions in working order,
## so wrong-side rows read left to right as their cells' opposites.


## The instructions, one line per entry.
static func for_pattern(pattern: Pattern) -> PackedStringArray:
	var letters: Dictionary[Color, String] = _colour_letters(pattern)
	var lines: PackedStringArray = PackedStringArray()
	var cast_on: String = "Cast on %d sts" % pattern.cast_on_count
	if letters.size() > 1:
		cast_on += " with colour %s" % letters[pattern.row_colours[0]]
	cast_on += "." if not pattern.in_the_round else ". Join to work in the round, taking care not to twist."
	lines.append(cast_on)
	# texts[i] is row i + 1's phrase, with the new stitch count after shaping.
	var texts: PackedStringArray = PackedStringArray()
	var counts: PackedInt32Array = pattern.row_stitch_counts()
	var previous_count: int = pattern.cast_on_count
	for row: int in range(1, pattern.chart.size() + 1):
		var text: String = _row_text(pattern, row)
		if counts[row - 1] != previous_count:
			text += " (%d sts)" % counts[row - 1]
		previous_count = counts[row - 1]
		texts.append(text)
	var row: int = 1
	while row <= texts.size():
		if row > 1 and pattern.row_colours[row - 1] != pattern.row_colours[row - 2]:
			lines.append("Change to colour %s." % letters[pattern.row_colours[row - 1]])
		var same: int = _matching_run(pattern, texts, row, 1)
		if same > 1:
			lines.append(_line(pattern, row, row + same - 1, texts[row - 1]))
			row += same
			continue
		var block: int = _repeating_block(pattern, texts, row)
		if block == 0:
			lines.append(_line(pattern, row, row, texts[row - 1]))
			row += 1
			continue
		for offset: int in block:
			lines.append(_line(pattern, row + offset, row + offset, texts[row + offset - 1]))
		var repeated: int = _matching_run(pattern, texts, row, block) - block
		lines.append("%ss %d-%d: rep %ss %d-%d." % [_row_word(pattern), row + block, row + block + repeated - 1,
			_row_word(pattern).to_lower(), row, row + block - 1])
		row += block + repeated
	lines.append("Bind off.")
	return lines


## The longest block of rows `block` long (2 to 4; even in flat work, so sides
## line up) that starts at `row` and repeats at least once right after, or 0.
static func _repeating_block(pattern: Pattern, texts: PackedStringArray, row: int) -> int:
	for block: int in range(2, 5):
		if not pattern.in_the_round and block % 2 == 1:
			continue
		if _matching_run(pattern, texts, row, block) >= 2 * block:
			return block
	return 0


## How many rows from `row` on repeat the `block` rows starting at `row` (the
## block itself included, whole repeats only), all in one colour.
static func _matching_run(pattern: Pattern, texts: PackedStringArray, row: int, block: int) -> int:
	var length: int = 0
	while row - 1 + length < texts.size():
		var index: int = row - 1 + length
		if texts[index] != texts[row - 1 + length % block]:
			break
		if pattern.row_colours[index] != pattern.row_colours[row - 1]:
			break
		length += 1
	return length - length % block


static func _row_word(pattern: Pattern) -> String:
	return "Round" if pattern.in_the_round else "Row"


static func _line(pattern: Pattern, first: int, last: int, text: String) -> String:
	var word: String = _row_word(pattern)
	if first != last:
		return "%ss %d-%d: %s" % [word, first, last, text]
	if pattern.in_the_round:
		return "%s %d: %s" % [word, first, text]
	return "%s %d (%s): %s" % [word, first, "WS" if first % 2 == 0 else "RS", text]


## One row's stitches as a phrase ending in a full stop.
static func _row_text(pattern: Pattern, row: int) -> String:
	var actions: Array[StringName] = pattern.right_side_working_order(row)
	if not pattern.in_the_round and row % 2 == 0:
		actions.reverse()
		for i: int in actions.size():
			actions[i] = StitchTypes.get_type(actions[i]).wrong_side_opposite
	var tokens: Array[Array] = _tokens(actions)
	if tokens.size() == 1 and tokens[0][0] in [StitchTypes.KNIT, StitchTypes.PURL]:
		return "%s to end." % StitchTypes.get_type(tokens[0][0]).abbreviation
	return _phrase(tokens) + "."


## Runs of knits and purls merged into [type, count]; every other stitch its own token.
static func _tokens(actions: Array[StringName]) -> Array[Array]:
	var tokens: Array[Array] = []
	for action: StringName in actions:
		var mergeable: bool = action in [StitchTypes.KNIT, StitchTypes.PURL]
		if mergeable and not tokens.is_empty() and tokens.back()[0] == action:
			tokens.back()[1] += 1
		else:
			tokens.append([action, 1])
	return tokens


## The shortest phrasing: a plain list, or prefix + *repeat* + suffix.
static func _phrase(tokens: Array[Array]) -> String:
	var n: int = tokens.size()
	var best: Vector3i = Vector3i(-1, 0, 0)  # prefix, unit, suffix lengths
	var best_score: int = n
	for prefix: int in n:
		for suffix: int in n - prefix:
			var body: int = n - prefix - suffix
			for unit: int in range(1, body / 2 + 1):
				if body % unit != 0 or prefix + unit + suffix >= best_score:
					continue
				if _is_periodic(tokens, prefix, body, unit):
					best = Vector3i(prefix, unit, suffix)
					best_score = prefix + unit + suffix
	if best.x < 0:
		return _list(tokens)
	var prefix_tokens: Array[Array] = tokens.slice(0, best.x)
	var unit_tokens: Array[Array] = tokens.slice(best.x, best.x + best.y)
	var suffix_tokens: Array[Array] = tokens.slice(n - best.z)
	var text: String = ""
	if not prefix_tokens.is_empty():
		text += _list(prefix_tokens) + ", "
	text += "*%s; rep from * to " % _list(unit_tokens)
	if suffix_tokens.is_empty():
		return text + "end"
	var last: int = 0
	for token: Array in suffix_tokens:
		last += StitchTypes.get_type(token[0]).loops_consumed * token[1]
	return text + ("last st" if last == 1 else "last %d sts" % last) + ", " + _list(suffix_tokens)


static func _is_periodic(tokens: Array[Array], start: int, length: int, unit: int) -> bool:
	for i: int in range(unit, length):
		if tokens[start + i] != tokens[start + i - unit]:
			return false
	return true


static func _list(tokens: Array[Array]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for token: Array in tokens:
		var abbreviation: String = StitchTypes.get_type(token[0]).abbreviation
		if token[0] in [StitchTypes.KNIT, StitchTypes.PURL]:
			parts.append("%s%d" % [abbreviation, token[1]])
		else:
			parts.append(abbreviation)
	return ", ".join(parts)


## Colour letters A, B, ... in order of first use.
static func _colour_letters(pattern: Pattern) -> Dictionary[Color, String]:
	var letters: Dictionary[Color, String] = {}
	for colour: Color in pattern.row_colours:
		if not letters.has(colour):
			letters[colour] = String.chr("A".unicode_at(0) + letters.size())
	return letters
