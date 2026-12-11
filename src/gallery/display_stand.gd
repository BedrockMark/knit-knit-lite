class_name DisplayStand
extends RefCounted
## How the Gallery shows a Product: on the stand for its Product Template, its
## relaxed fabric posed on it with fixed folds (no cloth simulation). A beanie
## sits on a mannequin head (MannequinHead), a scarf hangs over a rail
## (DisplayRail) and a dishcloth lies flat on a table (DisplayTable). The
## display stands on the floor (y = 0), centred on the turntable's axis (x = z = 0).
##
## Posing is pure maths and safe on a worker thread; build() makes the stand's
## nodes, on the main thread.

const WOOD := Color(0.62, 0.45, 0.3)
const MANNEQUIN := Color(0.9, 0.86, 0.8)

## The product's stitches as displayed, posed on the stand.
var frames: StitchFrames
## Half the thickness of the fabric as drawn: how far a stitch's centre keeps from the stand.
var _half_depth: float


func _init(stitch_size: Vector2) -> void:
	_half_depth = stitch_size.x * FabricRenderer.DEPTH_FACTOR * 0.5


## The stand for `template`'s products with `relaxed` (a fully relaxed product
## of stitches `stitch_size`) posed on it.
static func for_product(template: StringName, relaxed: StitchFrames, stitch_size: Vector2) -> DisplayStand:
	var stand: DisplayStand
	match template:
		ProductTemplates.BEANIE:
			stand = MannequinHead.new(stitch_size)
		ProductTemplates.SCARF:
			stand = DisplayRail.new(stitch_size)
		_:
			stand = DisplayTable.new(stitch_size)
	stand._pose(relaxed)
	return stand


## How far `point` is from the stand's surface: negative inside it.
func distance_from(_point: Vector3) -> float:
	return INF


## The stand's meshes, in the display's coordinates.
func build() -> Node3D:
	return Node3D.new()


## How far above the display the camera first looks down, in degrees.
func view_pitch_degrees() -> float:
	return 12.0


## The box holding the stand and the posed product.
func bounds() -> AABB:
	return frames.bounds().merge(_stand_bounds())


## How far the display reaches out from the turntable's axis.
func reach() -> float:
	var furthest: float = _stand_reach()
	for id: int in frames.size():
		var p: Vector3 = frames.frame(id).position
		furthest = maxf(furthest, Vector2(p.x, p.z).length())
	return furthest


## Sets `frames` from the relaxed product, posed in the display's coordinates.
func _pose(_relaxed: StitchFrames) -> void:
	pass


func _stand_bounds() -> AABB:
	return AABB()


func _stand_reach() -> float:
	return 0.0


## Each frame moved by `offset`.
static func _shifted(posed: Array[StitchFrame], offset: Vector3) -> Array[StitchFrame]:
	for frame: StitchFrame in posed:
		frame.position += offset
	return posed


static func _part(mesh: PrimitiveMesh, colour: Color, place: Transform3D) -> MeshInstance3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.8
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.transform = place
	return instance


static func _cylinder(radius: float, height: float, sides: int = 48) -> CylinderMesh:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	return mesh


## Distance from `point` to a solid upright cylinder with its base centre at `base`.
static func _cylinder_distance(point: Vector3, base: Vector3, radius: float, height: float) -> float:
	var local: Vector3 = point - base
	var outward: float = Vector2(local.x, local.z).length() - radius
	var vertical: float = absf(local.y - height * 0.5) - height * 0.5
	return _box_like_distance(outward, vertical)


## Combines the distances outside two slabs into one (negative inside both).
static func _box_like_distance(a: float, b: float) -> float:
	if a <= 0.0 and b <= 0.0:
		return maxf(a, b)
	return Vector2(maxf(a, 0.0), maxf(b, 0.0)).length()
