class_name StitchGraph
extends RefCounted
## The fabric as data: every stitch in the order it was made. Ids are indices.
## Produced by a KnittingSession; the only input to the relaxer and renderer.

var _in_the_round: bool
var _stitches: Array[Stitch] = []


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
	return 0 if _stitches.is_empty() else _stitches.back().round_index + 1


## The stitches of one round in working order.
func stitches_in_round(round_index: int) -> Array[Stitch]:
	return _stitches.filter(func(s: Stitch) -> bool: return s.round_index == round_index)


func equals(other: StitchGraph) -> bool:
	if size() != other.size() or _in_the_round != other.is_in_the_round():
		return false
	for id: int in size():
		if not _stitches[id].equals(other.get_stitch(id)):
			return false
	return true


## Adds a stitch made right after the previous one and returns its id.
func append(type: StringName, round_index: int, below: PackedInt32Array, wrong_side: bool) -> int:
	var id: int = _stitches.size()
	var neighbour: int = id - 1 if id > 0 else Stitch.NONE
	_stitches.append(Stitch.new(id, type, round_index, neighbour, below, wrong_side))
	return id
