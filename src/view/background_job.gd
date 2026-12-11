class_name BackgroundJob
extends RefCounted
## Work done on a worker thread: a subclass sets up its inputs, calls _start()
## and overrides _run(). Poll is_done() until it is true (or wait() for it); a
## job no longer wanted is let go with abandon(), which lets it finish in the
## background without blocking.

var _task: int = -1


## Whether _run() has finished.
func is_done() -> bool:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		wait()
	return _task < 0


## Blocks until _run() has finished.
func wait() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## Lets the job finish on its own: `tree` keeps it until its thread is done.
func abandon(tree: SceneTree) -> void:
	if not is_done():
		_finish_in_background(self, tree)


## Runs _run() on a worker thread; `description` names it in the debugger.
func _start(description: String) -> void:
	_task = WorkerThreadPool.add_task(_run, true, description)


## The work, on the worker thread.
func _run() -> void:
	pass


## Polls `job` every frame of `tree` (holding on to it) until it is done.
static func _finish_in_background(job: BackgroundJob, tree: SceneTree) -> void:
	var poll: Array[Callable] = []
	poll.append(func() -> void:
		if job.is_done():
			tree.process_frame.disconnect(poll[0]))
	tree.process_frame.connect(poll[0])
