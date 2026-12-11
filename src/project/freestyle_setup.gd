class_name FreestyleSetup
extends RefCounted
## How a Freestyle Project starts: a Product Template, a cast-on count and one
## yarn. There is no pattern to follow; the Pattern a Freestyle Product turns
## out to be is the worked chart of its session.

var template: StringName
var cast_on_count: int
var yarn: Yarn
## The template's construction method when set up (beanies in the round, the
## others flat); saved with the project, so changing a template later does not
## change how a saved project replays.
var in_the_round: bool


func _init(p_template: StringName, p_cast_on_count: int, p_yarn: Yarn) -> void:
	template = p_template
	cast_on_count = p_cast_on_count
	yarn = p_yarn
	in_the_round = ProductTemplates.create(template).in_the_round


## E.g. "Freestyle scarf".
func title() -> String:
	return "Freestyle %s" % String(template)


func new_session() -> KnittingSession:
	return KnittingSession.freestyle(in_the_round, cast_on_count)


## The Pattern `session` has knitted: its worked chart, in this yarn, titled
## e.g. "Freestyle scarf". Knittable once `session` is bound off.
func pattern_knitted(session: KnittingSession) -> Pattern:
	var worked: WorkedChart = WorkedChart.new(session)
	var chart: Array[Array] = []
	for row: int in range(1, worked.row_count() + 1):
		chart.append(worked.row(row))
	var pattern: Pattern = Pattern.new(template, in_the_round, cast_on_count, chart, yarn.weight)
	pattern.name = title()
	pattern.row_colours.fill(yarn.colour)
	return pattern
