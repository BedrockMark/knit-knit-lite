class_name StitchMeshLibrary
extends RefCounted
## One mesh per stitch type as it looks from the right side, behind a single
## interface, so the procedural placeholders here can be swapped for modelled
## meshes without touching the renderer. Meshes are unit-sized: x across the stitch (left to right as seen
## from the right side), y up the fabric, z out of the right side; the renderer
## scales them to the stitch's rest size.

const LEG_RADIUS := 0.17

static var _cache: Dictionary[StringName, Mesh] = {}


static func mesh_for(type: StringName) -> Mesh:
	if not _cache.has(type):
		_cache[type] = _build(type)
	return _cache[type]


static func _build(type: StringName) -> Mesh:
	match type:
		KnittingSession.CAST_ON, KnittingSession.BIND_OFF:
			return _merge([_leg(Vector2(-0.5, 0.0), Vector2(0.5, 0.0), LEG_RADIUS * 0.8)])
		StitchTypes.PURL, StitchTypes.SSP, StitchTypes.M1LP, StitchTypes.M1RP:
			# A horizontal bump standing out of the fabric. (Purlwise wrong-side
			# twins only show from the right side when worked on a right-side row.)
			return _merge([
				_leg(Vector2(-0.5, 0.0), Vector2(0.0, 0.2), LEG_RADIUS * 1.1, 0.1),
				_leg(Vector2(0.0, 0.2), Vector2(0.5, 0.0), LEG_RADIUS * 1.1, 0.1),
			])
		StitchTypes.P2TOG:
			return _merge([
				_leg(Vector2(-0.5, -0.1), Vector2(0.5, -0.1), LEG_RADIUS * 1.1, 0.1),
				_leg(Vector2(-0.5, 0.2), Vector2(0.5, 0.2), LEG_RADIUS * 1.1, 0.1),
			])
		StitchTypes.K2TOG:
			# Right-leaning: two stitches pulled together, the right one on top.
			return _merge([
				_leg(Vector2(0.0, -0.5), Vector2(-0.45, 0.85), LEG_RADIUS),
				_leg(Vector2(0.0, -0.5), Vector2(0.45, 0.85), LEG_RADIUS),
				_leg(Vector2(-0.35, -0.5), Vector2(0.5, 0.75), LEG_RADIUS * 0.9, 0.08),
			])
		StitchTypes.SSK:
			# Left-leaning mirror of k2tog.
			return _merge([
				_leg(Vector2(0.0, -0.5), Vector2(-0.45, 0.85), LEG_RADIUS),
				_leg(Vector2(0.0, -0.5), Vector2(0.45, 0.85), LEG_RADIUS),
				_leg(Vector2(0.35, -0.5), Vector2(-0.5, 0.75), LEG_RADIUS * 0.9, 0.08),
			])
		StitchTypes.YO:
			# An open loop: the hole a yarn over leaves.
			var ring: TorusMesh = TorusMesh.new()
			ring.inner_radius = 0.28
			ring.outer_radius = 0.28 + 2.0 * LEG_RADIUS * 0.8
			ring.rings = 16
			ring.ring_segments = 8
			return _merge([[ring, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.2, 0.0))]])
		StitchTypes.M1L, StitchTypes.M1R:
			# A twisted "V" whose legs cross at the base, leaning the way it is named.
			var lean: float = -0.12 if type == StitchTypes.M1L else 0.12
			return _merge([
				_leg(Vector2(0.12, -0.5), Vector2(-0.42 + lean, 0.85), LEG_RADIUS),
				_leg(Vector2(-0.12, -0.5), Vector2(0.42 + lean, 0.85), LEG_RADIUS, 0.06),
			])
		_:
			# Knit "V" (also the fallback for stitch types without their own mesh yet).
			return _merge([
				_leg(Vector2(0.0, -0.5), Vector2(-0.42, 0.85), LEG_RADIUS),
				_leg(Vector2(0.0, -0.5), Vector2(0.42, 0.85), LEG_RADIUS),
			])


## A capsule from `from` to `to` in the stitch plane, pushed out by `lift`.
static func _leg(from: Vector2, to: Vector2, radius: float, lift: float = 0.0) -> Array:
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = from.distance_to(to) + 2.0 * radius
	capsule.radial_segments = 12
	capsule.rings = 4
	var direction: Vector2 = (to - from).normalized()
	var angle: float = atan2(-direction.x, direction.y)
	var centre: Vector2 = (from + to) * 0.5
	var transform: Transform3D = Transform3D(Basis(Vector3.BACK, angle), Vector3(centre.x, centre.y, lift))
	return [capsule, transform]


static func _merge(parts: Array) -> Mesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in parts:
		tool.append_from(part[0], 0, part[1])
	return tool.commit()
