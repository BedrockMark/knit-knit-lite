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
## Knitted fabric bunches up along the round far more easily than it stretches:
## springs along the round resist compression only this much (relative to
## stretch), so a round squeezed by decreases shrinks smoothly instead of buckling.
const ROUND_GIVE := 1.0
## Weak bending springs along the round and up the fabric smooth the surface;
## along the round they also resist compression in full, which keeps a squeezed
## round (e.g. one with increases) from folding stitches past each other.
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

var _spring_a: PackedInt32Array = PackedInt32Array()
var _spring_b: PackedInt32Array = PackedInt32Array()
var _spring_rest: PackedFloat32Array = PackedFloat32Array()
var _spring_stretch: PackedFloat32Array = PackedFloat32Array()
var _spring_compress: PackedFloat32Array = PackedFloat32Array()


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
	_lay_out_new_stitches(graph)
	_iterate(graph, FULL_ITERATIONS, 0)
	_update_frames(graph)


## Warm start for Creation Mode: keeps relaxed positions, lays out stitches made
## (or drops stitches tinked) since the last call, and relaxes the newest
## stitches for a few iterations.
func relax_incrementally(graph: StitchGraph) -> void:
	if graph.size() < _positions.size():
		_positions.resize(graph.size())
	_lay_out_new_stitches(graph)
	_iterate(graph, INCREMENTAL_ITERATIONS, _first_unsettled_id(graph))
	_update_frames(graph)


## Number of stitches with a frame.
func size() -> int:
	return _frames.size()


func frame(id: int) -> StitchFrame:
	return _frames[id]


# --- Initial layout ---------------------------------------------------------

## The right side faces +z in flat work. The cast-on runs left to right (+x), so
## right-side rows, which start above the last cast-on loop, are worked right to
## left as seen from the right side, as in real knitting.
func _lay_out_new_stitches(graph: StitchGraph) -> void:
	var closed: bool = graph.is_in_the_round() and graph.round_count() > 1
	if closed != _cast_on_closed:
		# The join: the cast-on row bends into a ring (or straightens again when tinked back).
		_cast_on_closed = closed
		for id: int in _positions.size():
			if graph.get_stitch(id).round_index == 0:
				_positions[id] = _cast_on_position(graph, id)
	var round_sizes: PackedInt32Array = _round_sizes(graph)
	for id: int in range(_positions.size(), graph.size()):
		var stitch: Stitch = graph.get_stitch(id)
		if stitch.round_index == 0:
			_positions.append(_cast_on_position(graph, id))
		elif stitch.below.is_empty():
			_positions.append(_beside_position(graph, stitch))
		elif graph.is_in_the_round():
			_positions.append(_above_position_in_the_round(stitch, round_sizes))
		else:
			_positions.append(_parent_centre(stitch) + Vector3(0.0, _size.y, 0.0))


## Cast-on loops sit on a line until the round joins, then on a circle.
func _cast_on_position(graph: StitchGraph, id: int) -> Vector3:
	if not _cast_on_closed:
		return Vector3(id * _size.x, 0.0, 0.0)
	var count: int = graph.stitches_in_round(0).size()
	var radius: float = count * _size.x / TAU
	var angle: float = TAU * id / count
	return Vector3(radius * cos(angle), 0.0, radius * sin(angle))


## A stitch pulled through loops below sits above them; in a complete round its
## distance from the axis follows the round's stitch count.
func _above_position_in_the_round(stitch: Stitch, round_sizes: PackedInt32Array) -> Vector3:
	var parent: Vector3 = _parent_centre(stitch)
	var parent_radius: float = Vector2(parent.x, parent.z).length()
	var radius: float = parent_radius
	if stitch.round_index < round_sizes.size() - 1:
		radius = round_sizes[stitch.round_index] * _size.x / TAU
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


func _round_sizes(graph: StitchGraph) -> PackedInt32Array:
	var sizes: PackedInt32Array = PackedInt32Array()
	sizes.resize(graph.round_count())
	for id: int in graph.size():
		sizes[graph.get_stitch(id).round_index] += 1
	return sizes


# --- Relaxation -------------------------------------------------------------

func _first_unsettled_id(graph: StitchGraph) -> int:
	var settled_round: int = graph.round_count() - 1 - INCREMENTAL_WINDOW_ROUNDS
	if settled_round < 0:
		return 0
	var last_settled: Array[Stitch] = graph.stitches_in_round(settled_round)
	return last_settled.back().id + 1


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
			var stretch: float = length - _spring_rest[i]
			var stiffness: float = _spring_stretch[i] if stretch > 0.0 else _spring_compress[i]
			var correction: Vector3 = delta * (stretch / length * stiffness / (wa + wb))
			_positions[a] += correction * wa
			_positions[b] -= correction * wb


func _build_springs(graph: StitchGraph, first_movable: int) -> void:
	_spring_a = PackedInt32Array()
	_spring_b = PackedInt32Array()
	_spring_rest = PackedFloat32Array()
	_spring_stretch = PackedFloat32Array()
	_spring_compress = PackedFloat32Array()
	var width: float = _size.x
	var height: float = _size.y
	var last_round: int = graph.round_count() - 1
	for round_index: int in graph.round_count():
		var row: Array[Stitch] = graph.stitches_in_round(round_index)
		var ring: bool = graph.is_in_the_round() and round_index < last_round
		var n: int = row.size()
		var bend_rest: float = 2.0 * width * cos(PI / n) if ring and n > 2 else 2.0 * width
		for i: int in n:
			var stitch: Stitch = row[i]
			if i > 0:
				_add_spring(row[i - 1].id, stitch.id, width, 1.0, ROUND_GIVE, first_movable)
			if i > 1:
				_add_spring(row[i - 2].id, stitch.id, bend_rest, ROUND_BENDING_STIFFNESS, ROUND_BENDING_STIFFNESS, first_movable)
			if i > 0 and _are_side_by_side_plain_stitches(graph, row[i - 1], stitch):
				# Shear: each plain stitch stays above its own loop, not beside it.
				var diagonal: float = Vector2(width, height).length()
				_add_spring(row[i - 1].below[0], stitch.id, diagonal, SHEAR_STIFFNESS, SHEAR_STIFFNESS, first_movable)
				_add_spring(stitch.below[0], row[i - 1].id, diagonal, SHEAR_STIFFNESS, SHEAR_STIFFNESS, first_movable)
			if stitch.below.is_empty() and round_index > 0:
				# An increase hangs in the gap between its neighbours' loops below.
				if i > 0 and not row[i - 1].below.is_empty():
					_add_spring(row[i - 1].below[-1], stitch.id, Vector2(width * 0.5, height).length(),
						INCREASE_ANCHOR_STIFFNESS, INCREASE_ANCHOR_STIFFNESS, first_movable)
				if i < n - 1 and not row[i + 1].below.is_empty():
					_add_spring(row[i + 1].below[0], stitch.id, Vector2(width * 0.5, height).length(),
						INCREASE_ANCHOR_STIFFNESS, INCREASE_ANCHOR_STIFFNESS, first_movable)
			var parent_rest: float = height if stitch.below.size() < 2 else Vector2(width * 0.5, height).length()
			for parent: int in stitch.below:
				_add_spring(parent, stitch.id, parent_rest, 1.0, 1.0, first_movable)
				var grandparents: PackedInt32Array = graph.get_stitch(parent).below
				if stitch.below.size() == 1 and grandparents.size() == 1:
					_add_spring(grandparents[0], stitch.id, 2.0 * height, COLUMN_BENDING_STIFFNESS, COLUMN_BENDING_STIFFNESS, first_movable)
		if ring and n > 2:
			# Close the ring: the round's last stitch sits beside its first.
			_add_spring(row[n - 1].id, row[0].id, width, 1.0, ROUND_GIVE, first_movable)
			_add_spring(row[n - 2].id, row[0].id, bend_rest, ROUND_BENDING_STIFFNESS, ROUND_BENDING_STIFFNESS, first_movable)
			_add_spring(row[n - 1].id, row[1].id, bend_rest, ROUND_BENDING_STIFFNESS, ROUND_BENDING_STIFFNESS, first_movable)


## Two neighbouring stitches each pulled through one loop, the two loops
## themselves neighbours.
static func _are_side_by_side_plain_stitches(graph: StitchGraph, a: Stitch, b: Stitch) -> bool:
	if a.below.size() != 1 or b.below.size() != 1:
		return false
	var loop_a: Stitch = graph.get_stitch(a.below[0])
	var loop_b: Stitch = graph.get_stitch(b.below[0])
	return loop_a.needle_neighbour == loop_b.id or loop_b.needle_neighbour == loop_a.id


func _add_spring(a: int, b: int, rest: float, stretch: float, compress: float, first_movable: int) -> void:
	if a < first_movable and b < first_movable:
		return
	_spring_a.append(a)
	_spring_b.append(b)
	_spring_rest.append(rest)
	_spring_stretch.append(stretch)
	_spring_compress.append(compress)


# --- Frames -----------------------------------------------------------------

func _update_frames(graph: StitchGraph) -> void:
	var count: int = graph.size()
	var previous: PackedInt32Array = PackedInt32Array()
	var next: PackedInt32Array = PackedInt32Array()
	previous.resize(count)
	next.resize(count)
	previous.fill(Stitch.NONE)
	next.fill(Stitch.NONE)
	var above_sum: PackedVector3Array = PackedVector3Array()
	var above_count: PackedInt32Array = PackedInt32Array()
	above_sum.resize(count)
	above_count.resize(count)
	var last_round: int = graph.round_count() - 1
	for round_index: int in graph.round_count():
		var row: Array[Stitch] = graph.stitches_in_round(round_index)
		for i: int in row.size():
			if i > 0:
				previous[row[i].id] = row[i - 1].id
				next[row[i - 1].id] = row[i].id
			for parent: int in row[i].below:
				above_sum[parent] += _positions[row[i].id]
				above_count[parent] += 1
		if graph.is_in_the_round() and round_index < last_round and row.size() > 2:
			previous[row[0].id] = row.back().id
			next[row.back().id] = row[0].id
	_frames = []
	for id: int in count:
		var position: Vector3 = _positions[id]
		var before: Vector3 = _positions[previous[id]] if previous[id] != Stitch.NONE else position
		var after: Vector3 = _positions[next[id]] if next[id] != Stitch.NONE else position
		var tangent: Vector3 = (after - before).normalized()
		# Tangents follow right-side working order: flat rows worked in the other
		# direction (the cast-on and wrong-side rows) are flipped.
		if not graph.is_in_the_round() and graph.get_stitch(id).round_index % 2 == 0:
			tangent = -tangent
		if tangent == Vector3.ZERO:
			tangent = Vector3.LEFT
		# Up the column: from the loop(s) below to the stitch(es) above, through this one.
		var up: Vector3 = Vector3.ZERO
		var below: PackedInt32Array = graph.get_stitch(id).below
		if not below.is_empty():
			var parent: Vector3 = Vector3.ZERO
			for p: int in below:
				parent += _positions[p]
			up += (position - parent / below.size()).normalized()
		if above_count[id] > 0:
			up += (above_sum[id] / above_count[id] - position).normalized()
		if up.is_zero_approx():
			up = Vector3.UP
		var normal: Vector3 = up.cross(tangent).normalized()
		if normal == Vector3.ZERO:
			normal = Vector3.BACK
		tangent = normal.cross(up).normalized() if not up.is_zero_approx() else tangent
		_frames.append(StitchFrame.new(position, normal, tangent))
