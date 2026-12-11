class_name DisplayRail
extends DisplayStand
## A scarf's stand: a wooden rail on two posts with feet. The scarf hangs over
## the rail from the middle of its length (a fixed fold: no cloth simulation),
## its cast-on half down the front with the right side out, the rest down the
## back, with soft folds rippling across it as it hangs.

const RAIL_RADIUS := 0.012
const POST_RADIUS := 0.01
## Space between the scarf's edges and the posts, and between its ends and the floor.
const SIDE_ROOM := 0.03
const FLOOR_ROOM := 0.06
const FOOT_SIZE := Vector3(0.03, 0.02, 0.2)
## The folds: waves across the scarf this many to its width, this deep for their
## length, reaching full depth over this fraction of the hanging length.
const FOLDS_ACROSS := 1.5
const FOLD_DEPTH := 0.035
const FOLD_RAMP := 0.3

## Centre of the rail; it runs along x.
var _rail_centre: Vector3
## Half the rail's length: the posts stand at its ends.
var _half_span: float


func distance_from(point: Vector3) -> float:
	var local: Vector3 = point - _rail_centre
	var rail: float = DisplayStand._box_like_distance(Vector2(local.y, local.z).length() - RAIL_RADIUS,
		absf(local.x) - _half_span)
	var nearest: float = rail
	for side: float in [-1.0, 1.0]:
		var post_base: Vector3 = Vector3(side * _half_span, 0.0, 0.0)
		nearest = minf(nearest, DisplayStand._cylinder_distance(point, post_base, POST_RADIUS, _rail_centre.y))
		nearest = minf(nearest, _box_distance(point - post_base - Vector3(0.0, FOOT_SIZE.y * 0.5, 0.0), FOOT_SIZE * 0.5))
	return nearest


func build() -> Node3D:
	var stand: Node3D = Node3D.new()
	stand.name = "DisplayRail"
	var along_x: Basis = Basis(Vector3.BACK, PI * 0.5)
	stand.add_child(DisplayStand._part(DisplayStand._cylinder(RAIL_RADIUS, _half_span * 2.0 + POST_RADIUS * 2.0, 24),
		WOOD, Transform3D(along_x, _rail_centre)))
	for side: float in [-1.0, 1.0]:
		var x: float = side * _half_span
		stand.add_child(DisplayStand._part(DisplayStand._cylinder(POST_RADIUS, _rail_centre.y, 24), WOOD,
			Transform3D(Basis(), Vector3(x, _rail_centre.y * 0.5, 0.0))))
		var foot: BoxMesh = BoxMesh.new()
		foot.size = FOOT_SIZE
		stand.add_child(DisplayStand._part(foot, WOOD, Transform3D(Basis(), Vector3(x, FOOT_SIZE.y * 0.5, 0.0))))
	return stand


func _stand_bounds() -> AABB:
	var reach: Vector3 = Vector3(_half_span + POST_RADIUS, 0.0, FOOT_SIZE.z * 0.5)
	return AABB(-reach, Vector3(reach.x * 2.0, _rail_centre.y + RAIL_RADIUS, reach.z * 2.0))


func _stand_reach() -> float:
	return Vector2(_half_span + POST_RADIUS, FOOT_SIZE.z * 0.5).length()


func _pose(relaxed: StitchFrames) -> void:
	var box: AABB = relaxed.bounds()
	var centre: Vector3 = box.get_center()
	var bend: float = RAIL_RADIUS + _half_depth * 1.1
	var quarter: float = PI * 0.5 * bend
	var wavelength: float = maxf(box.size.x, _half_depth) / FOLDS_ACROSS
	var ramp: float = maxf(FOLD_RAMP * (box.size.y * 0.5 - quarter), _half_depth)
	var posed: Array[StitchFrame] = []
	var lowest: float = 0.0
	for id: int in relaxed.size():
		var frame: StitchFrame = relaxed.frame(id)
		var local: Vector3 = frame.position - centre
		var s: float = local.y
		# Along the scarf's length: where it lies (`at`), which way it runs and which way its right side faces.
		var at: Vector3
		var runs: Vector3
		var faces: Vector3
		if absf(s) <= quarter:
			var angle: float = s / bend
			at = Vector3(0.0, bend * cos(angle), -bend * sin(angle))
			runs = Vector3(0.0, -sin(angle), -cos(angle))
			faces = Vector3(0.0, cos(angle), -sin(angle))
		elif s > quarter:
			at = Vector3(0.0, quarter - s, -bend)
			runs = Vector3.DOWN
			faces = Vector3.FORWARD
		else:
			at = Vector3(0.0, s + quarter, bend)
			runs = Vector3.UP
			faces = Vector3.BACK
		# Folds deepen as it hangs; front and back fall differently.
		var hanging: float = maxf(absf(s) - quarter, 0.0)
		var depth: float = FOLD_DEPTH * wavelength * smoothstep(0.0, ramp, hanging)
		var phase: float = TAU * local.x / wavelength + (0.0 if s < 0.0 else PI * 0.5)
		var fold: float = depth * sin(phase)
		var slope: float = depth * TAU / wavelength * cos(phase)
		var position: Vector3 = Vector3(local.x, 0.0, 0.0) + at + (local.z + fold) * faces
		var normal: Vector3 = _bent(frame.normal, runs, faces)
		normal = (normal - slope * normal.dot(faces) * Vector3.RIGHT).normalized()
		var tangent: Vector3 = _bent(frame.tangent, runs, faces) + slope * frame.tangent.x * faces
		tangent = (tangent - normal * tangent.dot(normal)).normalized()
		posed.append(StitchFrame.new(position, normal, tangent))
		lowest = minf(lowest, position.y)
	_half_span = box.size.x * 0.5 + SIDE_ROOM
	_rail_centre = Vector3(0.0, FLOOR_ROOM - lowest, 0.0)
	frames = StitchFrames.of(DisplayStand._shifted(posed, _rail_centre))


## `vector` of the flat scarf (x across, y along, z out of the right side) bent
## to where the scarf runs along `runs` and faces `faces`.
static func _bent(vector: Vector3, runs: Vector3, faces: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, 0.0) + vector.y * runs + vector.z * faces


## Distance from `point` (relative to its centre) to a box with `half_size`.
static func _box_distance(point: Vector3, half_size: Vector3) -> float:
	var q: Vector3 = point.abs() - half_size
	return Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0)
