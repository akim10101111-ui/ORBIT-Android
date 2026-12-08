extends CharacterBody2D
class_name Tank

signal destroyed(tank)

const ShellScript = preload("res://shell.gd")

@export var player_controlled := false
@export var team := 0
@export var hp := 120
@export var move_speed := 190.0
@export var reload_time := 0.82
@export var tank_style := 0

var max_hp := 120
var reload := 0.0
var aim := Vector2.UP
var hull_angle := -PI / 2.0
var target: Node2D
var touch_move := Vector2.ZERO
var touch_aim := Vector2.ZERO
var fire_requested := false
var arena := Rect2(40, 40, 1200, 640)
var dead := false
var shot_damage := 36
var hit_flash := 0.0
var recoil := 0.0

func _ready() -> void:
	max_hp = hp
	collision_layer = 1
	collision_mask = 1
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(48, 62) if tank_style == 0 else Vector2(56, 68)
	collision.shape = shape
	add_child(collision)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if dead:
		return

	reload = maxf(0.0, reload - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	recoil = move_toward(recoil, 0.0, 90.0 * delta)

	var desired_velocity := Vector2.ZERO
	if player_controlled:
		var keyboard := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		var movement := touch_move if touch_move.length() > 0.05 else keyboard
		desired_velocity = movement * move_speed
		if Input.is_action_just_pressed("fire"):
			fire_requested = true
		if touch_aim.length() > 0.08:
			aim = touch_aim.normalized()
		elif movement.length() > 0.08:
			aim = movement.normalized()
	else:
		if is_instance_valid(target):
			var to_target := target.global_position - global_position
			var distance := to_target.length()
			var toward := to_target.normalized()
			if distance > 330.0:
				desired_velocity = toward * move_speed
			elif distance < 205.0:
				desired_velocity = -toward * move_speed * 0.48
			else:
				desired_velocity = toward.rotated(0.62) * move_speed * 0.62
			if distance > 0.1:
				aim = toward
			if reload <= 0.0 and distance < 690.0:
				fire_requested = true

	velocity = velocity.move_toward(desired_velocity, move_speed * 4.2 * delta)
	move_and_slide()

	if velocity.length() > 6.0:
		hull_angle = lerp_angle(hull_angle, velocity.angle(), minf(1.0, delta * 7.5))
	elif not player_controlled and aim.length() > 0.1:
		hull_angle = lerp_angle(hull_angle, aim.angle(), minf(1.0, delta * 2.2))

	global_position.x = clampf(global_position.x, arena.position.x + 30.0, arena.end.x - 30.0)
	global_position.y = clampf(global_position.y, arena.position.y + 34.0, arena.end.y - 34.0)

	if fire_requested:
		shoot()
		fire_requested = false

	queue_redraw()

func shoot() -> void:
	if dead or reload > 0.0 or aim.length() < 0.1:
		return
	reload = reload_time
	recoil = 9.0
	var projectile: Shell = ShellScript.new()
	projectile.direction = aim.normalized()
	projectile.team = team
	projectile.damage = shot_damage
	projectile.shell_color = Color("#f3c76f") if team == 0 else Color("#ff8b67")
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position + aim.normalized() * 48.0

func take_hit(damage: int) -> void:
	if dead:
		return
	hp -= damage
	hit_flash = 0.16
	if hp <= 0:
		hp = 0
		dead = true
		destroyed.emit(self)
		queue_free()
	else:
		queue_redraw()

func repair(amount: int) -> void:
	if dead:
		return
	hp = mini(max_hp, hp + amount)
	queue_redraw()

func _draw() -> void:
	var enemy := team != 0
	var hull_color := Color("#6c9870") if not enemy else Color("#a85e50")
	if tank_style == 1:
		hull_color = Color("#788d70") if not enemy else Color("#b47754")
	elif tank_style >= 2:
		hull_color = Color("#647d68") if not enemy else Color("#98624f")
	var hull_dark := hull_color.darkened(0.34)
	var hull_light := hull_color.lightened(0.22)
	var metal := Color("#aeb6a7")
	var track_color := Color("#202725")

	# Soft ground shadow.
	draw_set_transform(Vector2(4, 9), 0.0, Vector2(1.0, 1.18))
	draw_circle(Vector2.ZERO, 32.0 if tank_style == 0 else 36.0, Color(0.02, 0.04, 0.035, 0.42))
	draw_set_transform(Vector2.ZERO, hull_angle + PI / 2.0)

	var half_width := 25.0 if tank_style == 0 else 29.0
	var half_length := 32.0 if tank_style == 0 else 35.0

	# Wide tracks with individual tread plates and road wheels.
	for side in [-1, 1]:
		var track_x := float(side) * (half_width - 3.0)
		draw_rect(Rect2(track_x - 7.0, -half_length, 14.0, half_length * 2.0), Color("#111715"))
		draw_rect(Rect2(track_x - 4.8, -half_length + 3.0, 9.6, half_length * 2.0 - 6.0), track_color)
		for tread in range(8):
			var tread_y := -half_length + 5.0 + float(tread) * ((half_length * 2.0 - 10.0) / 7.0)
			draw_line(Vector2(track_x - 5.0, tread_y), Vector2(track_x + 5.0, tread_y), Color("#768078"), 1.6, true)
		for wheel_y in [-22.0, -8.0, 8.0, 22.0]:
			draw_circle(Vector2(track_x, wheel_y), 4.4, Color("#111715"))
			draw_circle(Vector2(track_x, wheel_y), 2.5, Color("#778078"))
			draw_circle(Vector2(track_x, wheel_y), 1.0, Color("#252e29"))

	# Armored hull silhouette and sloped glacis.
	var hull := PackedVector2Array([
		Vector2(-half_width + 7.0, -half_length),
		Vector2(half_width - 7.0, -half_length),
		Vector2(half_width, -half_length + 10.0),
		Vector2(half_width - 1.0, half_length - 9.0),
		Vector2(half_width - 9.0, half_length),
		Vector2(-half_width + 9.0, half_length),
		Vector2(-half_width + 1.0, half_length - 9.0),
		Vector2(-half_width, -half_length + 10.0)
	])
	draw_colored_polygon(hull, hull_dark)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-half_width + 5.0, -half_length + 3.0),
		Vector2(half_width - 5.0, -half_length + 3.0),
		Vector2(half_width - 4.0, half_length - 10.0),
		Vector2(-half_width + 4.0, half_length - 10.0)
	]), hull_color)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-half_width + 7.0, -half_length + 5.0),
		Vector2(half_width - 7.0, -half_length + 5.0),
		Vector2(half_width - 11.0, -4.0),
		Vector2(-half_width + 11.0, -4.0)
	]), hull_light)
	draw_line(Vector2(-half_width + 7.0, -half_length + 5.0), Vector2(half_width - 7.0, -half_length + 5.0), hull_color.lightened(0.28), 2.0, true)
	draw_line(Vector2(-half_width + 7.0, half_length - 8.0), Vector2(half_width - 7.0, half_length - 8.0), hull_dark, 2.0, true)

	# Engine deck, vents, front lights and armor seams.
	draw_rect(Rect2(-half_width + 8.0, half_length - 17.0, (half_width - 8.0) * 2.0, 7.0), hull_dark)
	for vent in range(4):
		var vent_x := -9.0 + float(vent) * 6.0
		draw_line(Vector2(vent_x, half_length - 15.0), Vector2(vent_x, half_length - 11.0), Color("#252e29"), 1.5)
	draw_circle(Vector2(-half_width + 7.0, -half_length + 9.0), 2.4, Color("#f1c96e"))
	draw_circle(Vector2(half_width - 7.0, -half_length + 9.0), 2.4, Color("#f1c96e"))
	draw_circle(Vector2(-half_width + 7.0, -half_length + 9.0), 1.0, Color("#fff2bd"))
	draw_circle(Vector2(half_width - 7.0, -half_length + 9.0), 1.0, Color("#fff2bd"))

	# Turret and gun rotate independently from the hull.
	draw_set_transform(Vector2.ZERO, aim.angle() + PI / 2.0)
	var turret_width := 17.0 if tank_style == 0 else (20.0 if tank_style == 1 else 22.0)
	var barrel_end := -57.0 if tank_style < 2 else -61.0
	draw_line(Vector2(0, -7.0 + recoil * 0.42), Vector2(0, barrel_end + recoil), Color("#151b18"), 16.0, true)
	draw_line(Vector2(0, -8.0 + recoil * 0.42), Vector2(0, barrel_end + recoil), Color("#66746a"), 10.0, true)
	draw_line(Vector2(-2.0, -14.0 + recoil * 0.42), Vector2(-2.0, barrel_end + 5.0 + recoil), Color("#a1aa9c"), 2.0, true)
	draw_rect(Rect2(-7.0, barrel_end - 1.0 + recoil, 14.0, 7.0), Color("#252d28"))
	draw_rect(Rect2(-5.0, barrel_end + 1.0 + recoil, 10.0, 2.0), Color("#899488"))

	var turret := PackedVector2Array([
		Vector2(-turret_width + 3.0, 5.0),
		Vector2(-turret_width, -9.0),
		Vector2(-turret_width + 6.0, -20.0),
		Vector2(turret_width - 6.0, -20.0),
		Vector2(turret_width, -9.0),
		Vector2(turret_width - 3.0, 5.0),
		Vector2(0.0, 14.0)
	])
	draw_colored_polygon(turret, hull_dark)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-turret_width + 4.0, 3.0),
		Vector2(-turret_width + 2.0, -9.0),
		Vector2(-turret_width + 7.0, -17.0),
		Vector2(turret_width - 7.0, -17.0),
		Vector2(turret_width - 2.0, -9.0),
		Vector2(turret_width - 4.0, 3.0),
		Vector2(0.0, 10.0)
	]), hull_color.lightened(0.08))
	draw_line(Vector2(-turret_width + 7.0, -16.0), Vector2(turret_width - 7.0, -16.0), hull_light, 2.0, true)
	draw_circle(Vector2.ZERO, 11.0 if tank_style < 2 else 13.0, hull_dark)
	draw_circle(Vector2.ZERO, 8.0 if tank_style < 2 else 10.0, hull_color)
	draw_circle(Vector2.ZERO, 4.0, hull_light)
	draw_circle(Vector2(0, 1), 2.0, Color("#26302a"))

	# Commander hatch and optics.
	draw_rect(Rect2(-6.0, -7.0, 12.0, 5.0), hull_dark)
	draw_rect(Rect2(-4.0, -6.0, 8.0, 2.0), hull_light)
	draw_rect(Rect2(-turret_width + 5.0, -3.0, 4.0, 3.0), Color("#26332c"))
	draw_rect(Rect2(turret_width - 9.0, -3.0, 4.0, 3.0), Color("#26332c"))
	draw_set_transform(Vector2.ZERO, 0.0)

	# Team markings and a clear, compact armor indicator.
	var mark_color := Color("#e6d39a") if not enemy else Color("#f0a08a")
	draw_rect(Rect2(-6.0, 23.0, 12.0, 3.0), mark_color)
	draw_rect(Rect2(-29.0, -48.0, 58.0, 6.0), Color("#111715"))
	var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	var bar_color := Color("#80d58b") if not enemy else Color("#e77965")
	draw_rect(Rect2(-28.0, -47.0, 56.0 * ratio, 4.0), bar_color)

	if hit_flash > 0.0:
		draw_rect(Rect2(-half_width + 5.0, -half_length + 4.0, (half_width - 5.0) * 2.0, (half_length - 5.0) * 2.0), Color(1.0, 0.92, 0.78, hit_flash * 2.5))
