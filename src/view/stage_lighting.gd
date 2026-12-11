class_name StageLighting
extends RefCounted
## The warm key and fill lights and the background every 3D view of the work uses.

const BACKGROUND := Color(0.95, 0.92, 0.86)


## Adds the lights and the world environment to `stage`.
static func add_to(stage: Node3D) -> void:
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45.0, 25.0, 0.0)
	light.light_energy = 1.1
	stage.add_child(light)
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30.0, 200.0, 0.0)
	fill.light_energy = 0.5
	stage.add_child(fill)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.9, 0.85, 0.8)
	environment.ambient_light_energy = 0.4
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	stage.add_child(world)
