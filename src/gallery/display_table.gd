class_name DisplayTable
extends DisplayStand
## A dishcloth's stand (and any other flat piece's): a small round wooden table
## on a pedestal; the piece lies flat on its top, right side up, its cast-on
## edge to the front.

## The top's radius over the piece's half-diagonal, its height over its radius,
## and its thickness.
const TOP_ROOM := 1.25
const HEIGHT_FACTOR := 0.6
const TOP_THICKNESS := 0.018
## The pedestal's radius and the foot's, over the top's.
const PEDESTAL_FILL := 0.12
const FOOT_FILL := 0.6
const FOOT_THICKNESS := 0.015

var _top_radius: float
## Height of the table top's upper surface.
var _top: float


func distance_from(point: Vector3) -> float:
	var top: float = DisplayStand._cylinder_distance(point, Vector3(0.0, _top - TOP_THICKNESS, 0.0), _top_radius,
		TOP_THICKNESS)
	var pedestal: float = DisplayStand._cylinder_distance(point, Vector3.ZERO, _top_radius * PEDESTAL_FILL, _top)
	var foot: float = DisplayStand._cylinder_distance(point, Vector3.ZERO, _top_radius * FOOT_FILL, FOOT_THICKNESS)
	return minf(top, minf(pedestal, foot))


## A flat piece is best seen from above.
func view_pitch_degrees() -> float:
	return 40.0


func build() -> Node3D:
	var stand: Node3D = Node3D.new()
	stand.name = "DisplayTable"
	stand.add_child(DisplayStand._part(DisplayStand._cylinder(_top_radius, TOP_THICKNESS), WOOD,
		Transform3D(Basis(), Vector3(0.0, _top - TOP_THICKNESS * 0.5, 0.0))))
	stand.add_child(DisplayStand._part(DisplayStand._cylinder(_top_radius * PEDESTAL_FILL, _top, 24), WOOD,
		Transform3D(Basis(), Vector3(0.0, _top * 0.5, 0.0))))
	stand.add_child(DisplayStand._part(DisplayStand._cylinder(_top_radius * FOOT_FILL, FOOT_THICKNESS), WOOD,
		Transform3D(Basis(), Vector3(0.0, FOOT_THICKNESS * 0.5, 0.0))))
	return stand


func _stand_bounds() -> AABB:
	return AABB(Vector3(-_top_radius, 0.0, -_top_radius), Vector3(_top_radius * 2.0, _top, _top_radius * 2.0))


func _stand_reach() -> float:
	return _top_radius


func _pose(relaxed: StitchFrames) -> void:
	var box: AABB = relaxed.bounds()
	var centre: Vector3 = box.get_center()
	_top_radius = TOP_ROOM * Vector2(box.size.x, box.size.y).length() * 0.5
	_top = HEIGHT_FACTOR * _top_radius
	var posed: Array[StitchFrame] = []
	var lowest: float = INF
	for id: int in relaxed.size():
		var frame: StitchFrame = relaxed.frame(id)
		# Laid down backwards: the right side (+z) turns up, rows run away from the front.
		var position: Vector3 = _laid_down(frame.position - centre)
		posed.append(StitchFrame.new(position, _laid_down(frame.normal), _laid_down(frame.tangent)))
		lowest = minf(lowest, position.y)
	frames = StitchFrames.of(DisplayStand._shifted(posed, Vector3(0.0, _top + _half_depth * 1.1 - lowest, 0.0)))


static func _laid_down(vector: Vector3) -> Vector3:
	return Vector3(vector.x, vector.z, -vector.y)
