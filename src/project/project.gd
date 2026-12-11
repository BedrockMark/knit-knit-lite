class_name Project
extends RefCounted
## A piece of knitting in progress in Creation Mode: the Knitting Session working
## it and either the Pattern it follows or, knitted Freestyle, how it was set up.
## Becomes a Product when bound off.

## The pattern followed; null for a Freestyle project.
var pattern: Pattern
## How a Freestyle project was set up; null for one following a pattern.
var freestyle: FreestyleSetup
var session: KnittingSession


func _init(p_pattern: Pattern, p_session: KnittingSession, p_freestyle: FreestyleSetup = null) -> void:
	assert((p_pattern == null) != (p_freestyle == null), "a project follows a pattern or is Freestyle")
	pattern = p_pattern
	freestyle = p_freestyle
	session = p_session


## A new project that knits `p_pattern` (which should pass Pattern.check()).
static func from_pattern(p_pattern: Pattern) -> Project:
	return Project.new(p_pattern, KnittingSession.from_pattern(p_pattern))


## A new Freestyle project: no pattern, any stitch, no Deviations.
static func from_freestyle(setup: FreestyleSetup) -> Project:
	return Project.new(null, setup.new_session(), setup)


func is_freestyle() -> bool:
	return freestyle != null


## The pattern's name or its Product Template's (e.g. "Scarf"), or e.g. "Freestyle scarf".
func title() -> String:
	return freestyle.title() if is_freestyle() else pattern.title()


func in_the_round() -> bool:
	return freestyle.in_the_round if is_freestyle() else pattern.in_the_round


func cast_on_count() -> int:
	return freestyle.cast_on_count if is_freestyle() else pattern.cast_on_count


## Rest width (x) and height (y) of one stitch, in metres, from the (first row's) yarn.
func stitch_size() -> Vector2:
	return freestyle.yarn.stitch_size() if is_freestyle() else pattern.yarn_for_row(1).stitch_size()


## The yarn colour of each round, the cast-on first; rounds past the end are in the last colour.
func round_colours() -> PackedColorArray:
	return PackedColorArray([freestyle.yarn.colour]) if is_freestyle() else pattern.round_colours()


## Where the knitting has got to, e.g. "Scarf, row 12".
func progress_text() -> String:
	match session.phase():
		KnittingSession.Phase.CASTING_ON:
			return "%s, casting on" % title()
		KnittingSession.Phase.BINDING_OFF:
			return "%s, binding off" % title()
		KnittingSession.Phase.FINISHED:
			return "%s, bound off" % title()
	return "%s, %s %d" % [title(), "round" if in_the_round() else "row", session.current_round()]


func is_finished() -> bool:
	return session.phase() == KnittingSession.Phase.FINISHED


## Bound off straight from the cast-on: nothing was knitted, so there is no
## Product to keep.
func is_empty() -> bool:
	return is_finished() and session.current_round() == 1


## The Product this project became once its last stitch was bound off. A
## Freestyle Product's Pattern is the chart of the stitches it was knitted with.
func to_product() -> Product:
	assert(is_finished() and not is_empty(), "only a bound-off project with knitting in it is a product")
	var followed: Pattern = freestyle.pattern_knitted(session) if is_freestyle() else pattern
	return Product.new(followed, session.action_log(), followed.yarns(), session.deviations(), session.stitch_graph())
