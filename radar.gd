extends Control

var player_unit: Node3D
var friendly_units: Array = []
var hostile_units: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)

func set_units(player: Node3D, allies: Array, enemies: Array) -> void:
	player_unit = player
	friendly_units = allies
	hostile_units = enemies
	queue_redraw()

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var panel := Rect2(Vector2.ZERO, size)
	draw_rect(panel, Color(0.055, 0.075, 0.07, 0.88), true)
	draw_rect(panel, Color("#7d8979"), false, 1.5)
	var map_rect := Rect2(Vector2(9, 25), size - Vector2(18, 34))
	for fraction in [0.25, 0.5, 0.75]:
		var x: float = map_rect.position.x + map_rect.size.x * float(fraction)
		var y: float = map_rect.position.y + map_rect.size.y * float(fraction)
		draw_line(Vector2(x, map_rect.position.y), Vector2(x, map_rect.end.y), Color(0.68, 0.72, 0.61, 0.18), 1.0)
		draw_line(Vector2(map_rect.position.x, y), Vector2(map_rect.end.x, y), Color(0.68, 0.72, 0.61, 0.18), 1.0)
	draw_rect(map_rect, Color(0.72, 0.7, 0.57, 0.12), false, 1.0)
	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(10, 17), "TACTICAL RADAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#e6d9b8"))
	for unit in friendly_units:
		if is_instance_valid(unit) and not unit.is_queued_for_deletion():
			_draw_unit(unit, map_rect, Color("#8bd59a"), 3.2)
	for unit in hostile_units:
		if is_instance_valid(unit) and not unit.is_queued_for_deletion():
			_draw_unit(unit, map_rect, Color("#ed806d"), 3.8)
	if is_instance_valid(player_unit):
		_draw_unit(player_unit, map_rect, Color("#f1d17e"), 5.0)

func _draw_unit(unit: Node3D, map_rect: Rect2, marker_color: Color, radius: float) -> void:
	var world := unit.global_position
	var x := map_rect.position.x + clampf((world.x + 73.0) / 146.0, 0.0, 1.0) * map_rect.size.x
	var y := map_rect.position.y + clampf((world.z + 73.0) / 146.0, 0.0, 1.0) * map_rect.size.y
	draw_circle(Vector2(x, y), radius + 1.5, Color("#18211d"))
	draw_circle(Vector2(x, y), radius, marker_color)
