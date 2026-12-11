class_name FabricRenderer
extends Node3D
## Draws a relaxed Stitch Graph: one instanced batch per stitch type (as seen
## from the right side), each instance placed on its stitch's frame, scaled to
## the stitch size and tinted with its round's yarn colour. Redrawing from a
## stitch id on only touches the stitches from there, so drawing after every
## stitch costs as much as the stitches the relaxer moved.

## How far a stitch mesh stands out of the fabric, relative to the stitch width.
const DEPTH_FACTOR := 0.8
## Deviation beads are this wide, relative to the stitch width; wide enough to show
## through both sides of the fabric.
const BEAD_SIZE := 0.45
const BEAD_COLOUR := Color(0.95, 0.75, 0.2)
const MIN_CAPACITY := 64

var _batches: Dictionary[StringName, MultiMeshInstance3D] = {}
## The stitch ids each batch draws, in instance order (ascending ids).
var _batch_ids: Dictionary[StringName, PackedInt32Array] = {}
var _material: StandardMaterial3D = _make_material()
var _beads: MultiMeshInstance3D


## Draws stitches `from_id` and up (everything with the default), keeping the
## instances of lower ids as drawn before. `round_colours[r]` tints round r;
## rounds past its end take its last colour.
func show_fabric(graph: StitchGraph, frames: StitchFrames, stitch_size: Vector2,
		round_colours: PackedColorArray, from_id: int = 0) -> void:
	assert(not round_colours.is_empty(), "need at least one colour")
	var count: int = mini(graph.size(), frames.size())
	var first_new: Dictionary[StringName, int] = {}
	for type: StringName in _batch_ids:
		var ids: PackedInt32Array = _batch_ids[type]
		var keep: int = ids.bsearch(from_id)
		ids.resize(keep)
		_batch_ids[type] = ids
		first_new[type] = keep
	for id: int in range(from_id, count):
		var type: StringName = _right_side_appearance(graph.get_stitch(id))
		if not _batch_ids.has(type):
			_batch_ids[type] = PackedInt32Array()
			first_new[type] = 0
		_batch_ids[type].append(id)
	for type: StringName in _batch_ids:
		var multimesh: MultiMesh = _batch(type).multimesh
		var ids: PackedInt32Array = _batch_ids[type]
		var first: int = first_new[type]
		if ids.size() > multimesh.instance_count:
			# Growing the buffer clears it: redraw the whole batch.
			multimesh.instance_count = maxi(MIN_CAPACITY, ids.size() * 2)
			first = 0
		for i: int in range(first, ids.size()):
			var stitch: Stitch = graph.get_stitch(ids[i])
			multimesh.set_instance_transform(i, _placement(frames.frame(ids[i]), stitch_size))
			multimesh.set_instance_color(i, round_colours[mini(stitch.round_index, round_colours.size() - 1)])
		multimesh.visible_instance_count = ids.size()


## Puts a bead on each of `ids` (the stitches Deviations made), replacing earlier
## beads; `bead_scale` makes them bigger, e.g. to show from further away.
func show_deviation_beads(ids: PackedInt32Array, frames: StitchFrames, stitch_size: Vector2,
		bead_scale: float = 1.0) -> void:
	if _beads == null:
		var bead: SphereMesh = SphereMesh.new()
		bead.radius = 0.5
		bead.height = 1.0
		bead.radial_segments = 12
		bead.rings = 6
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = bead
		_beads = MultiMeshInstance3D.new()
		_beads.name = "DeviationBeads"
		_beads.multimesh = multimesh
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = BEAD_COLOUR
		material.roughness = 0.4
		_beads.material_override = material
		add_child(_beads)
	var shown: PackedInt32Array = PackedInt32Array()
	for id: int in ids:
		if id < frames.size():
			shown.append(id)
	_beads.multimesh.instance_count = shown.size()
	for i: int in shown.size():
		var frame: StitchFrame = frames.frame(shown[i])
		_beads.multimesh.set_instance_transform(i,
			Transform3D(Basis.from_scale(Vector3.ONE * stitch_size.x * BEAD_SIZE * bead_scale), frame.position))


func _placement(frame: StitchFrame, stitch_size: Vector2) -> Transform3D:
	var basis: Basis = Basis(-frame.tangent * stitch_size.x, frame.up() * stitch_size.y,
		frame.normal * stitch_size.x * DEPTH_FACTOR)
	return Transform3D(basis, frame.position)


func _batch(type: StringName) -> MultiMeshInstance3D:
	if _batches.has(type):
		return _batches[type]
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = StitchMeshLibrary.mesh_for(type)
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.name = "Batch_%s" % type
	instance.multimesh = multimesh
	instance.material_override = _material
	add_child(instance)
	_batches[type] = instance
	return instance


static func _make_material() -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.95
	return material


## Stitches are drawn as seen from the right side: a stitch worked from the
## wrong side shows its wrong-side opposite (a wrong-side purl is a knit V).
static func _right_side_appearance(stitch: Stitch) -> StringName:
	if stitch.wrong_side and StitchTypes.has(stitch.type):
		return StitchTypes.get_type(stitch.type).wrong_side_opposite
	return stitch.type
