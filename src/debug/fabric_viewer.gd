extends Node3D
## Debug viewer: knits a scripted piece through the knitting core (following its
## expected actions through to the bind-off), relaxes it and renders it with an
## orbit camera.
## Keys: 1 = beanie, 2 = stockinette swatch, 3 = garter swatch, 4 = lace and
## increases swatch, 5 = beanie with one missed crown decrease,
## Space = re-knit stitch by stitch (incremental relaxation), F = fully relax.
## Run with `-- --screenshot=<path>` to save a screenshot and quit;
## `--fabric=<name>` (see FABRICS) and `--pitch=<deg>` pick what and from where.

const FABRICS: Array[StringName] = [&"beanie", &"stockinette", &"garter", &"lace", &"missed"]
## Action index of the first crown decrease in the beanie, knitted plain in "missed".
const MISSED_DECREASE_AT := 40 + 10 * 40 + 3
const STITCHES_PER_FRAME := 4

var _yarn: Yarn = Yarn.new(Color(0.85, 0.45, 0.4), Yarn.Weight.BULKY)
var _fabric: StringName = &"beanie"
var _session: KnittingSession
var _relaxer: FabricRelaxer
var _renderer: FabricRenderer
var _camera: OrbitCamera
var _animating: bool = false


func _ready() -> void:
	_build_stage()
	_show(StringName(_user_arg("--fabric=", "beanie")))
	var screenshot_path: String = _user_arg("--screenshot=", "")
	if not screenshot_path.is_empty():
		for i: int in 5:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(screenshot_path)
		get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			_show(FABRICS[key.keycode - KEY_1])
		KEY_SPACE:
			_session = _new_session()
			_relaxer = FabricRelaxer.new(_yarn.stitch_size())
			_animating = true
		KEY_F:
			_relaxer.relax_fully(_session.stitch_graph())
			_draw()


func _process(_delta: float) -> void:
	if not _animating:
		return
	var changed_from: int = _session.stitch_graph().size()
	for i: int in STITCHES_PER_FRAME:
		if _session.phase() == KnittingSession.Phase.FINISHED:
			_animating = false
			break
		_session.apply(_next_action())
		_relaxer.relax_incrementally(_session.stitch_graph())
		changed_from = mini(changed_from, _relaxer.first_changed_id())
	_draw(changed_from)


## Knits the whole piece, relaxes it fully and frames it.
func _show(fabric: StringName) -> void:
	_fabric = fabric
	_animating = false
	_session = _new_session()
	while _session.phase() != KnittingSession.Phase.FINISHED:
		_session.apply(_next_action())
	_relaxer = FabricRelaxer.relaxed(_session.stitch_graph(), _yarn.stitch_size())
	_draw()
	var bounds: AABB = AABB(_relaxer.frame(0).position, Vector3.ZERO)
	for id: int in _relaxer.size():
		bounds = bounds.expand(_relaxer.frame(id).position)
	_camera.target = bounds.get_center()
	_camera.distance = bounds.get_longest_axis_size() * 1.8
	_camera.yaw_degrees = 30.0 if _fabric == &"beanie" else 0.0
	_camera.refresh()


func _draw(from_id: int = 0) -> void:
	_renderer.show_fabric(_session.stitch_graph(), _relaxer, _yarn.stitch_size(),
		PackedColorArray([_yarn.colour]), from_id)


## The expected action, a knit for uncharted loops, or the planted Deviation.
func _next_action() -> StringName:
	if _fabric == &"missed" and _session.action_log().size() == MISSED_DECREASE_AT:
		return StitchTypes.KNIT
	var action: StringName = _session.expected_action()
	return StitchTypes.KNIT if action.is_empty() else action


func _new_session() -> KnittingSession:
	match _fabric:
		&"stockinette":
			return KnittingSession.flat(16, _rows(16, 20))
		&"garter":
			return KnittingSession.flat(16, _rows(16, 20, true))
		&"lace":
			return KnittingSession.flat(16, _lace_chart())
	return KnittingSession.in_the_round(40, _beanie_chart())


## Stockinette with eyelet rows (k1, yo, k2tog, ..., k1), then a widening section
## (k1, m1R, k to the last stitch, m1L, k1) and a narrowing one (k1, ssk, k, k2tog, k1).
func _lace_chart() -> Array[Array]:
	var k: StringName = StitchTypes.KNIT
	var chart: Array[Array] = _rows(16, 4)
	var eyelets: Array[StringName] = [k]
	eyelets.append_array(_repeat([StitchTypes.YO, StitchTypes.K2TOG], 7))
	eyelets.append(k)
	for i: int in 2:
		chart.append(eyelets)
		chart.append_array(_rows(16, 3))
	var width: int = 16
	for i: int in 3:
		var widen: Array[StringName] = [k, StitchTypes.M1R]
		widen.append_array(_repeat([k], width - 2))
		widen.append_array([StitchTypes.M1L, k])
		chart.append(widen)
		width += 2
		chart.append(_repeat([k], width))
	for i: int in 3:
		var narrow: Array[StringName] = [k, StitchTypes.SSK]
		narrow.append_array(_repeat([k], width - 6))
		narrow.append_array([StitchTypes.K2TOG, k])
		chart.append(narrow)
		width -= 2
		chart.append(_repeat([k], width))
	return chart


## `rows` chart rows of `width` stitches.
## Stockinette charts knit on right-side rows and purl on wrong-side rows (all
## knit from the right side); garter charts purl bumps on the wrong-side rows.
func _rows(width: int, rows: int, garter: bool = false) -> Array[Array]:
	var chart: Array[Array] = []
	for row: int in rows:
		var wrong_side: bool = row % 2 == 1
		var cell: StringName = StitchTypes.PURL if garter and wrong_side else StitchTypes.KNIT
		chart.append(_repeat([cell], width))
	return chart


func _beanie_chart() -> Array[Array]:
	var rounds: Array[Array] = []
	for i: int in 10:
		rounds.append(_repeat([StitchTypes.KNIT], 40))
	for knits: int in [3, 2, 1, 0]:
		var section: Array[StringName] = _repeat([StitchTypes.KNIT], knits)
		section.append(StitchTypes.K2TOG)
		rounds.append(_repeat(section, 8))
		if knits > 0:
			rounds.append(_repeat([StitchTypes.KNIT], 8 * (knits + 1)))
	rounds.append(_repeat([StitchTypes.K2TOG], 4))
	return rounds


func _repeat(section: Array[StringName], times: int) -> Array[StringName]:
	var result: Array[StringName] = []
	for i: int in times:
		result.append_array(section)
	return result


func _build_stage() -> void:
	_renderer = FabricRenderer.new()
	add_child(_renderer)
	_camera = OrbitCamera.new()
	_camera.pitch_degrees = float(_user_arg("--pitch=", "25"))
	add_child(_camera)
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


func _user_arg(prefix: String, default: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return default
