extends Control

signal movement_changed(value: Vector2)

var pointer_id := -1
var value := Vector2.ZERO
var active := false
var mouse_active := false
var radius := 66.0
var knob_radius := 31.0

func _ready() -> void:
	custom_minimum_size = Vector2(176, 176)
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and pointer_id == -1 and Rect2(Vector2.ZERO, size).has_point(to_local(touch.position)):
			pointer_id = touch.index
			active = true
			_update_value(to_local(touch.position))
			accept_event()
		elif not touch.pressed and touch.index == pointer_id:
			pointer_id = -1
			_reset_value()
			accept_event()
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == pointer_id:
		_update_value(to_local((event as InputEventScreenDrag).position))
		accept_event()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and Rect2(Vector2.ZERO, size).has_point(to_local(mouse.position)):
			mouse_active = true
			active = true
			_update_value(to_local(mouse.position))
			accept_event()
		elif not mouse.pressed and mouse_active:
			mouse_active = false
			_reset_value()
			accept_event()
	elif event is InputEventMouseMotion and mouse_active:
		_update_value(to_local((event as InputEventMouseMotion).position))
		accept_event()

func _update_value(local_position: Vector2) -> void:
	var offset := (local_position - size * 0.5).limit_length(radius)
	value = Vector2(offset.x / radius, offset.y / radius).limit_length(1.0)
	active = true
	movement_changed.emit(value)
	queue_redraw()

func _reset_value() -> void:
	value = Vector2.ZERO
	active = false
	movement_changed.emit(value)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, radius, Color(0.035, 0.055, 0.06, 0.58))
	draw_arc(center, radius, 0.0, TAU, 64, Color(0.72, 0.77, 0.68, 0.52), 2.0, true)
	draw_circle(center, radius * 0.63, Color(0.55, 0.61, 0.53, 0.12))
	var knob_center := center + value * radius
	draw_circle(knob_center, knob_radius + 5.0, Color(0.02, 0.03, 0.03, 0.5))
	draw_circle(knob_center, knob_radius, Color(0.36, 0.43, 0.39, 0.92) if active else Color(0.3, 0.36, 0.33, 0.78))
	draw_arc(knob_center, knob_radius, 0.0, TAU, 48, Color(0.82, 0.85, 0.78, 0.78), 2.0, true)
