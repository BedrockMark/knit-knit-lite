class_name FabricRenderer
extends Node3D
## Draws a relaxed Stitch Graph: one instanced batch per stitch type (as seen
## from the right side), each instance placed on its stitch's frame, scaled to
## the stitch size and tinted with its yarn colour.

## How far a stitch mesh stands out of the fabric, relative to the stitch width.
const DEPTH_FACTOR := 0.8

var _batches: Dictionary[StringName, MultiMeshInstance3D] = {}
var _material: StandardMaterial3D = _make_material()


func show_fabric(graph: StitchGraph, relaxer: FabricRelaxer, stitch_size: Vector2, colour: Color) -> void:
	var ids_by_type: Dictionary[StringName, PackedInt32Array] = {}
	for id: int in mini(graph.size(), relaxer.size()):
		var type: StringName = _right_side_appearance(graph.get_stitch(id))
		if not ids_by_type.has(type):
			ids_by_type[type] = PackedInt32Array()
		ids_by_type[type].append(id)
	for type: StringName in _batches:
		if not ids_by_type.has(type):
			_batches[type].multimesh.instance_count = 0
	for type: StringName in ids_by_type:
		var multimesh: MultiMesh = _batch(type).multimesh
		var ids: PackedInt32Array = ids_by_type[type]
		multimesh.instance_count = ids.size()
		for i: int in ids.size():
			var frame: StitchFrame = relaxer.frame(ids[i])
			var basis: Basis = Basis(-frame.tangent * stitch_size.x, frame.up() * stitch_size.y,
				frame.normal * stitch_size.x * DEPTH_FACTOR)
			multimesh.set_instance_transform(i, Transform3D(basis, frame.position))
			multimesh.set_instance_color(i, colour)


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
