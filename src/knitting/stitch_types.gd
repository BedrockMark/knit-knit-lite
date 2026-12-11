class_name StitchTypes
extends RefCounted
## The Stitch Type registry: the single definition of every stitch type.
## Adding a stitch type touches only this file (plus its mesh in StitchMeshLibrary).
##
## Every stitch type's wrong-side opposite is itself a stitch type that maps
## back, so any chart cell can be worked on a wrong-side row. The wrong-side
## twins (p2tog, ssp, m1Lp, m1Rp) take the key beside their right-side twin.

const KNIT := &"knit"
const PURL := &"purl"
const K2TOG := &"k2tog"
const P2TOG := &"p2tog"
const SSK := &"ssk"
const SSP := &"ssp"
const YO := &"yo"
const M1L := &"m1l"
const M1R := &"m1r"
const M1LP := &"m1lp"
const M1RP := &"m1rp"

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
		StitchType.new(P2TOG, "p2tog", K2TOG, KEY_G, 2, 1),
		StitchType.new(SSK, "ssk", SSP, KEY_S, 2, 1),
		StitchType.new(SSP, "ssp", SSK, KEY_D, 2, 1),
		StitchType.new(YO, "yo", YO, KEY_Y, 0, 1),
		StitchType.new(M1L, "m1L", M1LP, KEY_L, 0, 1),
		StitchType.new(M1R, "m1R", M1RP, KEY_R, 0, 1),
		StitchType.new(M1LP, "m1Lp", M1L, KEY_SEMICOLON, 0, 1),
		StitchType.new(M1RP, "m1Rp", M1R, KEY_E, 0, 1),
	]:
		types[type.id] = type
	return types
