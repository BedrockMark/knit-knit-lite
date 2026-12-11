class_name PreviewJob
extends BackgroundJob
## Knits a Pattern to the bind-off and fully relaxes it on a worker thread, for
## Design Mode's preview (a full relax of a scarf takes seconds).

var pattern: Pattern
## Set once done.
var graph: StitchGraph
## Set once done.
var relaxer: FabricRelaxer


## Starts knitting a copy of `p_pattern` on a worker thread.
func _init(p_pattern: Pattern) -> void:
	pattern = p_pattern.copy()
	_start("Design Mode preview")


func _run() -> void:
	var session: KnittingSession = KnittingSession.from_pattern(pattern)
	while session.phase() != KnittingSession.Phase.FINISHED:
		var action: StringName = session.expected_action()
		if session.apply(StitchTypes.KNIT if action.is_empty() else action) != KnittingSession.Result.ACCEPTED:
			break
	graph = session.stitch_graph()
	relaxer = FabricRelaxer.relaxed(graph, pattern.yarn_for_row(1).stitch_size())
