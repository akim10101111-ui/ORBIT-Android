extends Area2D
class_name Shell

var direction:=Vector2.UP
var team:=0
var speed:=560.0
var life:=2.0
var damage:=34
var hit_ids:={}
func _ready():
	collision_layer=2
	collision_mask=1
	var c=CollisionShape2D.new()
	var s=CircleShape2D.new()
	s.radius=7
	c.shape=s
	add_child(c)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _physics_process(delta):
	global_position+=direction.normalized()*speed*delta
	life-=delta
	if life<=0: queue_free()
	queue_redraw()

func _on_body_entered(body):
	if body is Tank and body.team!=team and not hit_ids.has(body.get_instance_id()):
		hit_ids[body.get_instance_id()]=true
		body.take_hit(damage)
		queue_free()
	elif body is StaticBody2D:
		queue_free()

func _on_area_entered(area):
	if area is Tank and area.team!=team and not hit_ids.has(area.get_instance_id()):
		hit_ids[area.get_instance_id()]=true
		area.take_hit(damage)
		queue_free()

func _draw():
	draw_circle(Vector2.ZERO,7,Color("#f4bd55"))
	draw_circle(Vector2.ZERO,3,Color("#fff2b7"))
