class_name StitchGraph
extends RefCounted
## The fabric as data: every stitch in the order it was made. Ids are indices.
## Produced by a KnittingSession; the only input to the relaxer and renderer.
## Stitches are made round by round, so each round is a run of consecutive ids.

var _in_the_round: bool
var _stitches: Array[Stitch] = []
## Id of the first stitch of each round.
var _round_starts: PackedInt32Array = PackedInt32Array()


func _init(p_in_the_round: bool) -> void:
	_in_the_round = p_in_the_round


## True for work in the round (a tube), false for flat work.
func is_in_the_round() -> bool:
	return _in_the_round


func size() -> int:
	return _stitches.size()


func get_stitch(id: int) -> Stitch:
	return _stitches[id]


## Number of rounds that hold at least one stitch, counting the cast-on as round 0.
func round_count() -> int:
	return _round_starts.size()


## Id of the first stitch of a round.
func first_in_round(round_index: int) -> int:
	return _round_starts[round_index]


## Number of stitches in a round.
func round_size(round_index: int) -> int:
	var end: int = _round_starts[round_index + 1] if round_index + 1 < _round_starts.size() else _stitches.size()
	return end - _round_starts[round_index]


## The stitches of one round in working order.
func stitches_in_round(round_index: int) -> Array[Stitch]:
	var first: int = _round_starts[round_index]
	return _stitches.slice(first, first + round_size(round_index))


func equals(other: StitchGraph) -> bool:
	if size() != other.size() or _in_the_round != other.is_in_the_round():
		return false
	for id: int in size():
		if not _stitches[id].equals(other.get_stitch(id)):
			return false
	return true


## Drops every stitch from id `count` on (tinked stitches).
func truncate(count: int) -> void:
	_stitches.resize(mini(count, _stitches.size()))
	while not _round_starts.is_empty() and _round_starts[-1] >= _stitches.size():
		_round_starts.resize(_round_starts.size() - 1)


## Adds a stitch made right after the previous one and returns its id.
func append(type: StringName, round_index: int, below: PackedInt32Array, wrong_side: bool) -> int:
	var id: int = _stitches.size()
	assert(round_index == round_count() - 1 or round_index == round_count(), "rounds are worked in order")
	if round_index == round_count():
		_round_starts.append(id)
	var neighbour: int = id - 1 if id > 0 else Stitch.NONE
	_stitches.append(Stitch.new(id, type, round_index, neighbour, below, wrong_side))
	return id
