class_name StitchFrame
extends RefCounted
## Where one stitch sits in 3D after relaxation.

var position: Vector3
## Out of the fabric, on the right side.
var normal: Vector3
## Along the row/round, in working direction.
var tangent: Vector3


func _init(p_position: Vector3, p_normal: Vector3, p_tangent: Vector3) -> void:
	position = p_position
	normal = p_normal
	tangent = p_tangent


## Up the fabric, towards the rows worked later (perpendicular to normal and tangent).
func up() -> Vector3:
	return tangent.cross(normal)


func equals(other: StitchFrame) -> bool:
	return position == other.position and normal == other.normal and tangent == other.tangent
