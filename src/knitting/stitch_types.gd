class_name StitchTypes
extends RefCounted
## The Stitch Type registry: the single definition of every stitch type.
## Adding a stitch type touches only this file (plus its mesh, later).

const KNIT := &"knit"
const PURL := &"purl"
const K2TOG := &"k2tog"
const P2TOG := &"p2tog"

static var _types: Dictionary[StringName, StitchType] = _define()


static func get_type(id: StringName) -> StitchType:
	assert(_types.has(id), "unknown stitch type: %s" % id)
	return _types[id]


static func has(id: StringName) -> bool:
	return _types.has(id)


## Stitch type ids in definition order.
static func ids() -> Array[StringName]:
	return _types.keys()


static func _define() -> Dictionary[StringName, StitchType]:
	var types: Dictionary[StringName, StitchType] = {}
	for type: StitchType in [
		StitchType.new(KNIT, "k", PURL, KEY_K, 1, 1),
		StitchType.new(PURL, "p", KNIT, KEY_P, 1, 1),
		StitchType.new(K2TOG, "k2tog", P2TOG, KEY_T, 2, 1),
		# Wrong-side twin of k2tog; G sits beside T on the keyboard.
		StitchType.new(P2TOG, "p2tog", K2TOG, KEY_G, 2, 1),
	]:
		types[type.id] = type
	return types
