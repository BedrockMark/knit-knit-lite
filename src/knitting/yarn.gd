class_name Yarn
extends RefCounted
## What stitches are made of: a colour and a yarn weight. The yarn weight sets
## the gauge, and the gauge sets the rest size of every stitch.

enum Weight { FINGERING, WORSTED, BULKY }

## Stitches and rows per 10 cm, per yarn weight.
const GAUGES: Dictionary[Weight, Vector2] = {
	Weight.FINGERING: Vector2(28, 36),
	Weight.WORSTED: Vector2(18, 24),
	Weight.BULKY: Vector2(12, 16),
}
const GAUGE_LENGTH_M := 0.1

var colour: Color
var weight: Weight


func _init(p_colour: Color, p_weight: Weight) -> void:
	colour = p_colour
	weight = p_weight


## Stitches (x) and rows (y) per 10 cm.
func gauge() -> Vector2:
	return GAUGES[weight]


## Rest width (x) and height (y) of one stitch, in metres.
func stitch_size() -> Vector2:
	return Vector2(GAUGE_LENGTH_M, GAUGE_LENGTH_M) / gauge()
