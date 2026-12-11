class_name PreviewJob
extends RefCounted
## Knits a Pattern to the bind-off and fully relaxes it on a worker thread, for
## Design Mode's preview (a full relax of a scarf takes seconds). Poll is_done()
## until it is true; a job no longer wanted is let go with abandon(), which lets
## it finish in the background without blocking.

var pattern: Pattern
## Set once done.
var graph: StitchGraph
## Set once done.
var relaxer: FabricRelaxer
var _task: int = -1


## Starts knitting a copy of `p_pattern` on a worker thread.
func _init(p_pattern: Pattern) -> void:
	pattern = p_pattern.copy()
	_task = WorkerThreadPool.add_task(_run, true, "Design Mode preview")


## Whether the product is knitted and relaxed (`graph` and `relaxer` are set).
func is_done() -> bool:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	return _task < 0


## Lets the job finish on its own: `tree` keeps it until its thread is done.
func abandon(tree: SceneTree) -> void:
	if not is_done():
		_finish_in_background(self, tree)


## Polls `job` every frame of `tree` (holding on to it) until it is done.
static func _finish_in_background(job: PreviewJob, tree: SceneTree) -> void:
	var poll: Array[Callable] = []
	poll.append(func() -> void:
		if job.is_done():
			tree.process_frame.disconnect(poll[0]))
	tree.process_frame.connect(poll[0])


func _run() -> void:
	var session: KnittingSession = KnittingSession.from_pattern(pattern)
	while session.phase() != KnittingSession.Phase.FINISHED:
		var action: StringName = session.expected_action()
		if session.apply(StitchTypes.KNIT if action.is_empty() else action) != KnittingSession.Result.ACCEPTED:
			break
	graph = session.stitch_graph()
	relaxer = FabricRelaxer.relaxed(graph, pattern.yarn_for_row(1).stitch_size())
