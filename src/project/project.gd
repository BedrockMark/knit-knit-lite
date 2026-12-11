class_name Project
extends RefCounted
## A piece of knitting in progress in Creation Mode: the Pattern it follows and
## the Knitting Session working it. Becomes a Product when bound off.

var pattern: Pattern
var session: KnittingSession


func _init(p_pattern: Pattern, p_session: KnittingSession) -> void:
	pattern = p_pattern
	session = p_session


## A new project that knits `pattern` (which should pass Pattern.check()).
static func from_pattern(p_pattern: Pattern) -> Project:
	return Project.new(p_pattern, KnittingSession.from_pattern(p_pattern))


## The pattern's name, or its Product Template's (e.g. "Scarf").
func title() -> String:
	return pattern.title()


## Where the knitting has got to, e.g. "Scarf, row 12".
func progress_text() -> String:
	match session.phase():
		KnittingSession.Phase.CASTING_ON:
			return "%s, casting on" % title()
		KnittingSession.Phase.BINDING_OFF:
			return "%s, binding off" % title()
		KnittingSession.Phase.FINISHED:
			return "%s, bound off" % title()
	return "%s, %s %d" % [title(), "round" if pattern.in_the_round else "row", session.current_round()]


func is_finished() -> bool:
	return session.phase() == KnittingSession.Phase.FINISHED


## The Product this project became once its last stitch was bound off.
func to_product() -> Product:
	assert(is_finished(), "only a bound-off project is a product")
	return Product.new(pattern, session.action_log(), pattern.yarns(), session.deviations(), session.stitch_graph())
