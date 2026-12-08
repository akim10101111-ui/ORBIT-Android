extends Area2D
class_name Shell
var direction := Vector2.UP
var team := 0
var speed := 520.0
var life := 1.8
var damage := 34

func _ready():
    collision_layer = 2
    collision_mask = 1
    var c := CollisionShape2D.new()
    var s := CircleShape2D.new()
    s.radius = 7
    c.shape = s
    add_child(c)
    body_entered.connect(_on_body_entered)
    area_entered.connect(_on_area_entered)

func _physics_process(delta):
    global_position += direction.normalized()*speed*delta
    life -= delta
    if life <= 0: queue_free()
    queue_redraw()

func _on_body_entered(body):
    if body is Tank and body.team != team:
        body.take_hit(damage)
        queue_free()

func _on_area_entered(area):
    if area is Tank and area.team != team:
        area.take_hit(damage)
        queue_free()

func _draw():
    draw_circle(Vector2.ZERO, 6, Color("#ffd35a"))
    draw_circle(Vector2.ZERO, 3, Color("#fff4b0"))
