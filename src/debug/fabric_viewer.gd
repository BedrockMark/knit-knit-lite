extends Node3D
## Debug viewer: knits a scripted beanie through the knitting core, relaxes it
## and renders it with an orbit camera.
## Keys: Space = re-knit stitch by stitch (incremental relaxation), F = fully relax.
## Run with `-- --screenshot=<path>` to save a screenshot and quit (`--pitch=<deg>` sets the view angle).

## Bulky yarn: about 12 stitches and 16 rounds per 10 cm (metres per stitch).
const STITCH_SIZE := Vector2(0.1 / 12.0, 0.1 / 16.0)
const CAST_ON_COUNT := 40
const YARN_COLOUR := Color(0.85, 0.45, 0.4)
const STITCHES_PER_FRAME := 4

var _session: KnittingSession
var _relaxer: FabricRelaxer
var _renderer: FabricRenderer
var _actions: Array[StringName] = []
var _next_action: int = 0
var _animating: bool = false


func _ready() -> void:
	_build_stage()
	_actions = _beanie_actions()
	_session = _knit(_actions.size())
	_relaxer = FabricRelaxer.relaxed(_session.stitch_graph(), STITCH_SIZE)
	_renderer.show_fabric(_session.stitch_graph(), _relaxer, STITCH_SIZE, YARN_COLOUR)
	var screenshot_path: String = _screenshot_path()
	if not screenshot_path.is_empty():
		for i: int in 5:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(screenshot_path)
		get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_SPACE:
		_session = _knit(0)
		_relaxer = FabricRelaxer.new(STITCH_SIZE)
		_next_action = 0
		_animating = true
	elif key.keycode == KEY_F:
		_relaxer.relax_fully(_session.stitch_graph())
		_renderer.show_fabric(_session.stitch_graph(), _relaxer, STITCH_SIZE, YARN_COLOUR)


func _process(_delta: float) -> void:
	if not _animating:
		return
	for i: int in STITCHES_PER_FRAME:
		if _next_action >= _actions.size():
			_animating = false
			break
		_session.apply(_actions[_next_action])
		_next_action += 1
		_relaxer.relax_incrementally(_session.stitch_graph())
	_renderer.show_fabric(_session.stitch_graph(), _relaxer, STITCH_SIZE, YARN_COLOUR)


func _knit(count: int) -> KnittingSession:
	var session: KnittingSession = KnittingSession.in_the_round(CAST_ON_COUNT, _beanie_chart())
	for i: int in count:
		session.apply(_actions[i])
	return session


func _build_stage() -> void:
	_renderer = FabricRenderer.new()
	add_child(_renderer)
	var camera: OrbitCamera = OrbitCamera.new()
	camera.target = Vector3(0.0, 0.04, 0.0)
	camera.distance = 0.17
	camera.pitch_degrees = float(_user_arg("--pitch=", "25"))
	add_child(camera)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	light.shadow_enabled = true
	add_child(light)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.95, 0.92, 0.86)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.9, 0.85, 0.8)
	environment.ambient_light_energy = 0.35
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _beanie_chart() -> Array[Array]:
	var rounds: Array[Array] = []
	for i: int in 10:
		rounds.append(_repeat([StitchTypes.KNIT], CAST_ON_COUNT))
	for knits: int in [3, 2, 1, 0]:
		var section: Array[StringName] = _repeat([StitchTypes.KNIT], knits)
		section.append(StitchTypes.K2TOG)
		rounds.append(_repeat(section, 8))
		if knits > 0:
			rounds.append(_repeat([StitchTypes.KNIT], 8 * (knits + 1)))
	rounds.append(_repeat([StitchTypes.K2TOG], 4))
	return rounds


func _beanie_actions() -> Array[StringName]:
	var actions: Array[StringName] = _repeat([KnittingSession.CAST_ON], CAST_ON_COUNT)
	for chart_round: Array in _beanie_chart():
		actions.append_array(chart_round)
	return actions


func _repeat(section: Array[StringName], times: int) -> Array[StringName]:
	var result: Array[StringName] = []
	for i: int in times:
		result.append_array(section)
	return result


func _screenshot_path() -> String:
	return _user_arg("--screenshot=", "")


func _user_arg(prefix: String, default: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return default
