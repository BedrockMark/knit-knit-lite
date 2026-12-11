class_name FabricRelaxer
extends RefCounted
## The Fabric Relaxer (ADR 0001): turns a Stitch Graph into a 3D frame per
## stitch. Springs join needle neighbours in the same round (rest width) and
## each stitch to the stitch(es) it was pulled through (rest height), with weak
## bending and shear springs for smoothness. Work in the round starts from a cylinder
## whose radius per round follows that round's stitch count, so decreases close
## the crown. Deterministic: the same graph always relaxes to the same frames.

const FULL_ITERATIONS := 300
const INCREMENTAL_ITERATIONS := 4
## Incremental relaxation moves only the newest stitches (this many rounds back);
## older fabric is treated as settled.
const INCREMENTAL_WINDOW_ROUNDS := 2
## Weak bending springs along the round and up the fabric smooth the surface;
## along the round they also keep a squeezed round (e.g. one with increases) from
## folding stitches past each other.
const ROUND_BENDING_STIFFNESS := 0.1
const COLUMN_BENDING_STIFFNESS := 0.1
## Increases have no loop below; they are loosely tied to their neighbours' loops
## instead (stiffer ties squeeze an increase out past its neighbour).
const INCREASE_ANCHOR_STIFFNESS := 0.2
## Diagonal springs from a stitch to its neighbour's loop below keep plain stitches
## above their own loops.
const SHEAR_STIFFNESS := 0.3

## Rest width (along the round) and height (between rounds) of one stitch.
var _size: Vector2
var _positions: PackedVector3Array = PackedVector3Array()
var _frames: Array[StitchFrame] = []
var _cast_on_closed: bool = false
var _first_changed: int = 0

var _spring_a: PackedInt32Array = PackedInt32Array()
var _spring_b: PackedInt32Array = PackedInt32Array()
var _spring_rest: PackedFloat32Array = PackedFloat32Array()
var _spring_stiffness: PackedFloat32Array = PackedFloat32Array()


func _init(stitch_size: Vector2) -> void:
	assert(stitch_size.x > 0.0 and stitch_size.y > 0.0, "stitch size must be positive")
	_size = stitch_size


## A relaxer that has fully relaxed `graph`.
static func relaxed(graph: StitchGraph, stitch_size: Vector2) -> FabricRelaxer:
	var relaxer: FabricRelaxer = FabricRelaxer.new(stitch_size)
	relaxer.relax_fully(graph)
	return relaxer


## Lays the whole graph out afresh and relaxes it to rest (Design Mode preview, Gallery).
func relax_fully(graph: StitchGraph) -> void:
	_positions = PackedVector3Array()
	_cast_on_closed = false
	_lay_out_new_stitches(graph, true)
	_iterate(graph, FULL_ITERATIONS, 0)
	_update_frames(graph, 0)


## Warm start for Creation Mode: keeps relaxed positions, lays out stitches made
## (or drops stitches tinked) since the last call, and relaxes the newest
## stitches for a few iterations. Costs only as much as those newest rounds.
func relax_incrementally(graph: StitchGraph) -> void:
	if graph.size() < _positions.size():
		_positions.resize(graph.size())
	var first_moved: int = _positions.size()
	if _lay_out_new_stitches(graph):
		first_moved = 0
	var first_movable: int = _first_unsettled_id(graph)
	_iterate(graph, INCREMENTAL_ITERATIONS, first_movable)
	_update_frames(graph, mini(first_moved, first_movable))


## Number of stitches with a frame.
func size() -> int:
	return _frames.size()


func frame(id: int) -> StitchFrame:
	return _frames[id]


## The lowest stitch id whose frame the last relaxation changed (or added);
## frames below it are as they were.
func first_changed_id() -> int:
	return _first_changed


# --- Initial layout ---------------------------------------------------------

## The right side faces +z in flat work. The cast-on runs left to right (+x), so
## right-side rows, which start above the last cast-on loop, are worked right to
## left as seen from the right side, as in real knitting.
## With `space_rows`, each round is spread to its rest width once laid out, so
## stitches the round below has no loop for (stacked increases) do not start on
## top of their neighbours. Returns true if stitches laid out before moved (the join).
func _lay_out_new_stitches(graph: StitchGraph, space_rows: bool = false) -> bool:
	var closed: bool = graph.is_in_the_round() and graph.round_count() > 1
	var joined: bool = closed != _cast_on_closed
	if joined:
		# The join: the cast-on row bends into a ring (or straightens again when tinked back).
		_cast_on_closed = closed
		for id: int in _positions.size():
			if graph.get_stitch(id).round_index == 0:
				_positions[id] = _cast_on_position(graph, id)
	var round_start: int = _positions.size()
	for id: int in range(_positions.size(), graph.size()):
		var stitch: Stitch = graph.get_stitch(id)
		if stitch.round_index == 0:
			_positions.append(_cast_on_position(graph, id))
		elif stitch.below.is_empty():
			_positions.append(_beside_position(graph, stitch))
		elif graph.is_in_the_round():
			_positions.append(_above_position_in_the_round(graph, stitch))
		else:
			_positions.append(_parent_centre(stitch) + Vector3(0.0, _size.y, 0.0))
		var round_ends: bool = id == graph.size() - 1 or graph.get_stitch(id + 1).round_index != stitch.round_index
		if round_ends:
			if space_rows and stitch.round_index > 0:
				_space_evenly(graph, round_start, id + 1)
			round_start = id + 1
	return joined


## Spreads the stitches `first`..`end - 1` (one round) to rest width: a flat row
## along its line about its centre, a joined round evenly around its ring from
## its first stitch. A round still open at the top of the work is left as laid.
func _space_evenly(graph: StitchGraph, first: int, end: int) -> void:
	var count: int = end - first
	if not graph.is_in_the_round():
		var centre: float = 0.0
		for id: int in range(first, end):
			centre += _positions[id].x
		centre /= count
		# Right-side rows (odd) are worked towards -x.
		var step: float = -_size.x if graph.get_stitch(first).round_index % 2 == 1 else _size.x
		for i: int in count:
			_positions[first + i].x = centre + (i - (count - 1) * 0.5) * step
		return
	if end == graph.size() or count < 3:
		return
	var start_angle: float = atan2(_positions[first].z, _positions[first].x)
	for i: int in count:
		var p: Vector3 = _positions[first + i]
		var radius: float = Vector2(p.x, p.z).length()
		var angle: float = start_angle + TAU * i / count
		_positions[first + i] = Vector3(radius * cos(angle), p.y, radius * sin(angle))


## Cast-on loops sit on a line until the round joins, then on a circle.
func _cast_on_position(graph: StitchGraph, id: int) -> Vector3:
	if not _cast_on_closed:
		return Vector3(id * _size.x, 0.0, 0.0)
	var count: int = graph.round_size(0)
	var radius: float = count * _size.x / TAU
	var angle: float = TAU * id / count
	return Vector3(radius * cos(angle), 0.0, radius * sin(angle))


## A stitch pulled through loops below sits above them; in a complete round its
## distance from the axis follows the round's stitch count.
func _above_position_in_the_round(graph: StitchGraph, stitch: Stitch) -> Vector3:
	var parent: Vector3 = _parent_centre(stitch)
	var parent_radius: float = Vector2(parent.x, parent.z).length()
	var radius: float = parent_radius
	if stitch.round_index < graph.round_count() - 1:
		radius = graph.round_size(stitch.round_index) * _size.x / TAU
	var rise: float = sqrt(maxf(_size.y * _size.y - pow(radius - parent_radius, 2.0), pow(_size.y * 0.25, 2.0)))
	var angle: float = atan2(parent.z, parent.x)
	return Vector3(radius * cos(angle), parent.y + rise, radius * sin(angle))


func _parent_centre(stitch: Stitch) -> Vector3:
	var centre: Vector3 = Vector3.ZERO
	for id: int in stitch.below:
		centre += _positions[id]
	return centre / stitch.below.size()


## A stitch with nothing below (an increase) starts half a stitch on from its
## neighbour in working direction, between it and the next stitch.
func _beside_position(graph: StitchGraph, stitch: Stitch) -> Vector3:
	if stitch.needle_neighbour == Stitch.NONE:
		return Vector3.ZERO
	var neighbour: Vector3 = _positions[stitch.needle_neighbour]
	if not graph.is_in_the_round():
		return neighbour + Vector3(0.5 * _size.x if stitch.wrong_side else -0.5 * _size.x, 0.0, 0.0)
	var radius: float = maxf(Vector2(neighbour.x, neighbour.z).length(), _size.x)
	return neighbour.rotated(Vector3.DOWN, 0.5 * _size.x / radius)


# --- Relaxation -------------------------------------------------------------

func _first_unsettled_id(graph: StitchGraph) -> int:
	var settled_round: int = graph.round_count() - 1 - INCREMENTAL_WINDOW_ROUNDS
	if settled_round < 0:
		return 0
	return graph.first_in_round(settled_round + 1)


func _iterate(graph: StitchGraph, iterations: int, first_movable: int) -> void:
	_build_springs(graph, first_movable)
	for iteration: int in iterations:
		for i: int in _spring_a.size():
			var a: int = _spring_a[i]
			var b: int = _spring_b[i]
			var wa: float = 1.0 if a >= first_movable else 0.0
			var wb: float = 1.0 if b >= first_movable else 0.0
			var delta: Vector3 = _positions[b] - _positions[a]
			var length: float = delta.length()
			if length < 1e-9:
				continue
			var correction: Vector3 = delta * ((length - _spring_rest[i]) / length * _spring_stiffness[i] / (wa + wb))
			_positions[a] += correction * wa
			_positions[b] -= correction * wb


func _build_springs(graph: StitchGraph, first_movable: int) -> void:
	_spring_a = PackedInt32Array()
	_spring_b = PackedInt32Array()
	_spring_rest = PackedFloat32Array()
	_spring_stiffness = PackedFloat32Array()
	var width: float = _size.x
	var height: float = _size.y
	var last_round: int = graph.round_count() - 1
	# Each spring is added with the later-made of its stitches, so rounds before the
	# first movable stitch's round would only add springs between settled stitches.
	var first_round: int = (graph.get_stitch(first_movable).round_index if first_movable < graph.size()
		else graph.round_count())
	for round_index: int in range(first_round, graph.round_count()):
		var row: Array[Stitch] = graph.stitches_in_round(round_index)
		var ring: bool = graph.is_in_the_round() and round_index < last_round
		var n: int = row.size()
		var bend_rest: float = 2.0 * width * cos(PI / n) if ring and n > 2 else 2.0 * width
		for i: int in n:
			var stitch: Stitch = row[i]
			if i > 0:
				_add_spring(row[i - 1].id, stitch.id, width, 1.0, first_movable)
			if i > 1:
				_add_spring(row[i - 2].id, stitch.id, bend_rest, ROUND_BENDING_STIFFNESS, first_movable)
			if i > 0 and _are_side_by_side_plain_stitches(graph, row[i - 1], stitch):
				# Shear: each plain stitch stays above its own loop, not beside it.
				var diagonal: float = Vector2(width, height).length()
				_add_spring(row[i - 1].below[0], stitch.id, diagonal, SHEAR_STIFFNESS, first_movable)
				_add_spring(stitch.below[0], row[i - 1].id, diagonal, SHEAR_STIFFNESS, first_movable)
			if stitch.below.is_empty() and round_index > 0:
				# An increase hangs in the gap between its neighbours' loops below.
				if i > 0 and not row[i - 1].below.is_empty():
					_add_spring(row[i - 1].below[-1], stitch.id, Vector2(width * 0.5, height).length(),
						INCREASE_ANCHOR_STIFFNESS, first_movable)
				if i < n - 1 and not row[i + 1].below.is_empty():
					_add_spring(row[i + 1].below[0], stitch.id, Vector2(width * 0.5, height).length(),
						INCREASE_ANCHOR_STIFFNESS, first_movable)
			var parent_rest: float = height if stitch.below.size() < 2 else Vector2(width * 0.5, height).length()
			for parent: int in stitch.below:
				_add_spring(parent, stitch.id, parent_rest, 1.0, first_movable)
				var grandparents: PackedInt32Array = graph.get_stitch(parent).below
				if stitch.below.size() == 1 and grandparents.size() == 1:
					_add_spring(grandparents[0], stitch.id, 2.0 * height, COLUMN_BENDING_STIFFNESS, first_movable)
		if ring and n > 2:
			# Close the ring: the round's last stitch sits beside its first.
			_add_spring(row[n - 1].id, row[0].id, width, 1.0, first_movable)
			_add_spring(row[n - 2].id, row[0].id, bend_rest, ROUND_BENDING_STIFFNESS, first_movable)
			_add_spring(row[n - 1].id, row[1].id, bend_rest, ROUND_BENDING_STIFFNESS, first_movable)


## Two neighbouring stitches each pulled through one loop, the two loops
## themselves neighbours.
static func _are_side_by_side_plain_stitches(graph: StitchGraph, a: Stitch, b: Stitch) -> bool:
	if a.below.size() != 1 or b.below.size() != 1:
		return false
	var loop_a: Stitch = graph.get_stitch(a.below[0])
	var loop_b: Stitch = graph.get_stitch(b.below[0])
	return loop_a.needle_neighbour == loop_b.id or loop_b.needle_neighbour == loop_a.id


func _add_spring(a: int, b: int, rest: float, stiffness: float, first_movable: int) -> void:
	if a < first_movable and b < first_movable:
		return
	_spring_a.append(a)
	_spring_b.append(b)
	_spring_rest.append(rest)
	_spring_stiffness.append(stiffness)


# --- Frames -----------------------------------------------------------------

## Recomputes the frames of every round from the one below `from_id`'s round
## (whose stitches above may have moved) to the top; frames below are kept.
func _update_frames(graph: StitchGraph, from_id: int) -> void:
	var count: int = graph.size()
	_frames.resize(count)
	if from_id >= count:
		_first_changed = count
		return
	var first_round: int = maxi(graph.get_stitch(from_id).round_index - 1, 0)
	var first: int = graph.first_in_round(first_round)
	_first_changed = first
	# Where the stitches pulled through each loop sit, for ids from `first` on.
	var above_sum: PackedVector3Array = PackedVector3Array()
	var above_count: PackedInt32Array = PackedInt32Array()
	above_sum.resize(count - first)
	above_count.resize(count - first)
	for id: int in range(first, count):
		for parent: int in graph.get_stitch(id).below:
			if parent >= first:
				above_sum[parent - first] += _positions[id]
				above_count[parent - first] += 1
	var last_round: int = graph.round_count() - 1
	for round_index: int in range(first_round, graph.round_count()):
		var start: int = graph.first_in_round(round_index)
		var n: int = graph.round_size(round_index)
		var ring: bool = graph.is_in_the_round() and round_index < last_round and n > 2
		for i: int in n:
			var id: int = start + i
			var previous: int = id - 1 if i > 0 else (start + n - 1 if ring else Stitch.NONE)
			var next: int = id + 1 if i < n - 1 else (start if ring else Stitch.NONE)
			var above: Vector3 = Vector3.INF
			if above_count[id - first] > 0:
				above = above_sum[id - first] / above_count[id - first]
			_frames[id] = _frame(graph.get_stitch(id), previous, next, above, graph.is_in_the_round())


## The frame of `stitch` from its round neighbours, the loop(s) below it and the
## centre of the stitches above it (Vector3.INF if none).
func _frame(stitch: Stitch, previous: int, next: int, above: Vector3, in_the_round: bool) -> StitchFrame:
	var position: Vector3 = _positions[stitch.id]
	var before: Vector3 = _positions[previous] if previous != Stitch.NONE else position
	var after: Vector3 = _positions[next] if next != Stitch.NONE else position
	var tangent: Vector3 = (after - before).normalized()
	# Tangents follow right-side working order: flat rows worked in the other
	# direction (the cast-on and wrong-side rows) are flipped.
	if not in_the_round and stitch.round_index % 2 == 0:
		tangent = -tangent
	if tangent == Vector3.ZERO:
		tangent = Vector3.LEFT
	# Up the column: from the loop(s) below to the stitch(es) above, through this one.
	var up: Vector3 = Vector3.ZERO
	if not stitch.below.is_empty():
		up += (position - _parent_centre(stitch)).normalized()
	if above != Vector3.INF:
		up += (above - position).normalized()
	if up.is_zero_approx():
		up = Vector3.UP
	var normal: Vector3 = up.cross(tangent).normalized()
	if normal == Vector3.ZERO:
		normal = Vector3.BACK
	tangent = normal.cross(up).normalized()
	return StitchFrame.new(position, normal, tangent)
