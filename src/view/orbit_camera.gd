class_name OrbitCamera
extends Camera3D
## Orbits a target point: drag with the left or right mouse button to orbit,
## scroll to zoom.

@export var target: Vector3 = Vector3.ZERO
@export var distance: float = 1.0
@export var min_distance: float = 0.05
@export var max_distance: float = 10.0
@export_range(-89.0, 89.0) var pitch_degrees: float = 20.0
@export var yaw_degrees: float = 30.0
@export var drag_sensitivity: float = 0.3
@export var zoom_step: float = 1.1
## Shifts the view sideways by this fraction of the distance (positive: the
## target appears left of centre), e.g. to keep it clear of a side panel.
@export var side_shift: float = 0.0


func _ready() -> void:
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and motion.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		yaw_degrees -= motion.relative.x * drag_sensitivity
		pitch_degrees = clampf(pitch_degrees + motion.relative.y * drag_sensitivity, -89.0, 89.0)
		refresh()
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(distance / zoom_step, min_distance)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(distance * zoom_step, max_distance)
		refresh()


## Moves the camera to match target, distance, pitch and yaw.
func refresh() -> void:
	var pitch: float = deg_to_rad(pitch_degrees)
	var yaw: float = deg_to_rad(yaw_degrees)
	var offset: Vector3 = Vector3(cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw)) * distance
	look_at_from_position(target + offset, target, Vector3.UP)
	h_offset = side_shift * distance
