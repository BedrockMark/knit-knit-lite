class_name MannequinHead
extends DisplayStand
## A beanie's stand: an egg-shaped mannequin head on a neck and a round base.
## The head fills the hat and is raised until it meets the crown, so the crown
## rests on it. A long hat's brim is folded up into a cuff (a fixed fold) so the
## hat ends near the brow instead of over the face, as a long beanie is worn.

## Head height over width, as a mannequin head's (crown to chin over ear to ear).
const HEAD_ASPECT := 1.4
## The head's radius over the hat's.
const HEAD_FILL := 0.97
## Where the hat's edge should end, below the head's widest point, over its height.
const BROW_DROP := 0.1
## The cuff takes at most this fraction of the hat's height.
const MAX_CUFF := 0.35
## Neck radius, its length below the chin, and the base's radius and height, over the head's radius.
const NECK_FILL := 0.42
const NECK_LENGTH := 0.55
const BASE_RADIUS := 1.2
const BASE_HEIGHT := 0.2

var _head_centre: Vector3
var _head_radii: Vector3
var _neck_radius: float
## The top of the base, where the neck starts.
var _base_top: float
var _base_radius: float
var _base_height: float


func distance_from(point: Vector3) -> float:
	var head: float = _ellipsoid_distance(point - _head_centre, _head_radii)
	var neck: float = DisplayStand._cylinder_distance(point, Vector3(0.0, _base_top, 0.0), _neck_radius,
		_head_centre.y - _base_top)
	var base: float = DisplayStand._cylinder_distance(point, Vector3.ZERO, _base_radius, _base_height)
	return minf(head, minf(neck, base))


func build() -> Node3D:
	var stand: Node3D = Node3D.new()
	stand.name = "MannequinHead"
	var head: SphereMesh = SphereMesh.new()
	head.radius = _head_radii.x
	head.height = _head_radii.y * 2.0
	head.radial_segments = 48
	head.rings = 24
	stand.add_child(DisplayStand._part(head, MANNEQUIN, Transform3D(Basis(), _head_centre)))
	var neck_height: float = _head_centre.y - _base_top
	stand.add_child(DisplayStand._part(DisplayStand._cylinder(_neck_radius, neck_height), MANNEQUIN,
		Transform3D(Basis(), Vector3(0.0, _base_top + neck_height * 0.5, 0.0))))
	stand.add_child(DisplayStand._part(DisplayStand._cylinder(_base_radius, _base_height), WOOD,
		Transform3D(Basis(), Vector3(0.0, _base_height * 0.5, 0.0))))
	return stand


func _stand_bounds() -> AABB:
	var top: float = _head_centre.y + _head_radii.y
	return AABB(Vector3(-_base_radius, 0.0, -_base_radius), Vector3(_base_radius * 2.0, top, _base_radius * 2.0))


func _stand_reach() -> float:
	return _base_radius


func _pose(relaxed: StitchFrames) -> void:
	var box: AABB = relaxed.bounds()
	var bottom: float = box.position.y
	var height: float = box.size.y
	# The hat's axis and radius, from its lower half (above it the crown closes).
	var lower: PackedVector2Array = PackedVector2Array()
	for id: int in relaxed.size():
		var p: Vector3 = relaxed.frame(id).position
		if p.y <= bottom + height * 0.5:
			lower.append(Vector2(p.x, p.z))
	var axis: Vector2 = Vector2.ZERO
	for across: Vector2 in lower:
		axis += across
	axis /= maxf(lower.size(), 1.0)
	var radii: PackedFloat32Array = PackedFloat32Array()
	for across: Vector2 in lower:
		radii.append((across - axis).length())
	radii.sort()
	var hat_radius: float = radii[radii.size() / 2] if not radii.is_empty() else height * 0.3
	var radius: float = maxf(HEAD_FILL * hat_radius - _half_depth, _half_depth)
	_head_radii = Vector3(radius, radius * HEAD_ASPECT, radius)
	_head_centre = Vector3(axis.x, _highest_head_centre(relaxed, axis, bottom + height * 0.5,
		box.end.y - _head_radii.y * 0.5), axis.y)
	var cuff: float = clampf(_head_centre.y - BROW_DROP * _head_radii.y * 2.0 - bottom, 0.0, MAX_CUFF * height)
	var posed: Array[StitchFrame] = []
	for id: int in relaxed.size():
		posed.append(_folded(relaxed.frame(id), axis, bottom + cuff, hat_radius))
	var lowest: float = bottom + cuff
	_neck_radius = NECK_FILL * radius
	_base_radius = BASE_RADIUS * radius
	_base_height = BASE_HEIGHT * radius
	_base_top = minf(_head_centre.y - _head_radii.y - NECK_LENGTH * radius, lowest - 0.3 * radius)
	# Stand the base on the floor, the hat's axis on the turntable's.
	var offset: Vector3 = Vector3(-axis.x, _base_height - _base_top, -axis.y)
	frames = StitchFrames.of(DisplayStand._shifted(posed, offset))
	_head_centre += offset
	_base_top = _base_height


## The highest the head's centre can be (at most `limit`) with no stitch above
## `from_height` inside the head, kept half the fabric's depth (and a little) out.
func _highest_head_centre(relaxed: StitchFrames, axis: Vector2, from_height: float, limit: float) -> float:
	var clearance: float = _half_depth * 1.1
	var across: float = _head_radii.x + clearance
	var up: float = _head_radii.y + clearance
	var centre: float = limit
	for id: int in relaxed.size():
		var p: Vector3 = relaxed.frame(id).position
		var out: float = (Vector2(p.x, p.z) - axis).length()
		if p.y >= from_height and out < across:
			centre = minf(centre, p.y - up * sqrt(1.0 - pow(out / across, 2.0)))
	return centre


## `frame` as displayed: stitches below `fold` are turned up over the outside
## of the hat, wrong side out, as a cuff.
func _folded(frame: StitchFrame, axis: Vector2, fold: float, hat_radius: float) -> StitchFrame:
	var p: Vector3 = frame.position
	if p.y >= fold:
		return StitchFrame.new(p, frame.normal, frame.tangent)
	var outward: Vector2 = Vector2(p.x, p.z) - axis
	var out: float = maxf(outward.length(), hat_radius) + _half_depth * 2.2
	var flat: Vector2 = axis + outward.normalized() * out
	var mirror: Vector3 = Vector3(1.0, -1.0, 1.0)
	return StitchFrame.new(Vector3(flat.x, 2.0 * fold - p.y, flat.y), -(frame.normal * mirror), frame.tangent * mirror)


## Approximate distance from `point` (relative to the centre) to an ellipsoid
## with `radii`; exact along its axes (Inigo Quilez's bound).
static func _ellipsoid_distance(point: Vector3, radii: Vector3) -> float:
	var k0: float = (point / radii).length()
	var k1: float = (point / (radii * radii)).length()
	if k1 == 0.0:
		return -radii[radii.min_axis_index()]
	return k0 * (k0 - 1.0) / k1
