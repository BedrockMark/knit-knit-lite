class_name StitchFrames
extends RefCounted
## Where each stitch of a Stitch Graph sits in 3D: one StitchFrame per stitch id,
## from 0. The Fabric Relaxer makes them; the Fabric Renderer draws them; a
## Gallery display stand bends a relaxed product's frames into place.

var _frames: Array[StitchFrame] = []


## Frames given one per stitch id.
static func of(frames: Array[StitchFrame]) -> StitchFrames:
	var made: StitchFrames = StitchFrames.new()
	made._frames = frames
	return made


## Number of stitches with a frame.
func size() -> int:
	return _frames.size()


## Where stitch `id` sits.
func frame(id: int) -> StitchFrame:
	return _frames[id]


## The smallest box holding every stitch's position (empty at the origin when there are none).
func bounds() -> AABB:
	if _frames.is_empty():
		return AABB()
	var box: AABB = AABB(_frames[0].position, Vector3.ZERO)
	for stitch_frame: StitchFrame in _frames:
		box = box.expand(stitch_frame.position)
	return box
