extends Area2D
class_name Shell

var direction := Vector2.UP
var team := 0
var speed := 680.0
var life := 2.0
var damage := 34
var shell_color := Color("#f3c76f")
var exploding := false
var impact_age := 0.0
var impact_color := Color("#f3c76f")
var impact_power := 1.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	monitoring = true
	monitorable = false
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 7.0
	collision.shape = shape
	add_child(collision)
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if exploding:
		impact_age += delta
		if impact_age >= 0.24:
			queue_free()
			return
		queue_redraw()
		return

	global_position += direction.normalized() * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	queue_redraw()

func _on_body_entered(body: Node2D) -> void:
	if exploding:
		return
	if body is Tank and body.team != team:
		body.take_hit(damage)
		_detonate(Color("#ffb66d") if team == 0 else Color("#ff8b72"), 1.0)
	elif body is StaticBody2D:
		_detonate(Color("#d4c39b"), 0.72)

func _detonate(color: Color, power: float) -> void:
	exploding = true
	impact_color = color
	impact_power = power
	impact_age = 0.0
	collision_layer = 0
	collision_mask = 0
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	queue_redraw()

func _draw() -> void:
	if exploding:
		var progress := clampf(impact_age / 0.24, 0.0, 1.0)
		var radius := (5.0 + progress * 25.0) * impact_power
		var alpha := 1.0 - progress
		draw_circle(Vector2.ZERO, radius * 0.42, Color(impact_color.r, impact_color.g, impact_color.b, alpha * 0.48))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(1.0, 0.86, 0.62, alpha), 3.0 * (1.0 - progress) + 0.5, true)
		for i in range(8):
			var angle := TAU * float(i) / 8.0
			var start := Vector2.RIGHT.rotated(angle) * radius * 0.48
			var finish := Vector2.RIGHT.rotated(angle) * radius * 0.92
			draw_line(start, finish, Color(impact_color.r, impact_color.g, impact_color.b, alpha), 2.4 * (1.0 - progress) + 0.4, true)
	else:
		draw_line(-direction.normalized() * 17.0, Vector2.ZERO, Color(shell_color.r, shell_color.g, shell_color.b, 0.42), 4.0, true)
		draw_circle(Vector2.ZERO, 7.0, Color("#31271b"))
		draw_circle(Vector2.ZERO, 4.8, shell_color)
		draw_circle(Vector2(-1.5, -1.5), 2.0, Color("#fff1c4"))
