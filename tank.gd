extends CharacterBody2D
class_name Tank

signal destroyed(tank)

@export var player_controlled := false
@export var team := 0
@export var hp := 100
@export var move_speed := 190.0
@export var reload_time := 0.8
@export var tank_style := 0
var max_hp := 100
var reload := 0.0
var aim := Vector2.UP
var target: Node2D
var touch_move := Vector2.ZERO
var touch_aim := Vector2.ZERO
var fire_requested := false
var arena := Rect2(40,40,1200,640)
var dead := false

func _ready():
	max_hp=hp
	collision_layer=1
	collision_mask=1
	var c=CollisionShape2D.new()
	var s=RectangleShape2D.new()
	s.size=Vector2(46,56) if tank_style==0 else Vector2(58,68)
	c.shape=s
	add_child(c)

func _physics_process(delta):
	if dead: return
	reload=maxf(0.0,reload-delta)
	if player_controlled:
		var v=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		if touch_move.length()>0.1: v=touch_move
		velocity=v*move_speed
		if v.length()>0.1: aim=v.normalized()
		if touch_aim.length()>0.1: aim=touch_aim.normalized()
		if Input.is_action_just_pressed("ui_accept"): fire_requested=true
	else:
		if is_instance_valid(target):
			var to_target=target.global_position-global_position
			var distance=to_target.length()
			# Pursue, then orbit slightly instead of stacking directly on the player.
			var desired=to_target.normalized()
			if distance>300: velocity=desired*move_speed
			elif distance<190: velocity=-desired*move_speed*0.55
			else: velocity=desired.rotated(0.55)*move_speed*0.35
			if distance>1: aim=desired
			if reload<=0 and distance<660: shoot()
	move_and_slide()
	global_position.x=clampf(global_position.x,arena.position.x,arena.end.x)
	global_position.y=clampf(global_position.y,arena.position.y,arena.end.y)
	if fire_requested:
		shoot()
		fire_requested=false
	queue_redraw()

func shoot():
	if dead or reload>0 or aim.length()<0.1: return
	reload=reload_time
	var shell=preload("res://shell.gd").new()
	shell.global_position=global_position+aim*42
	shell.direction=aim
	shell.team=team
	shell.damage=24 if team==1 else 36
	get_tree().current_scene.add_child(shell)

func take_hit(damage:int):
	if dead: return
	hp-=damage
	if hp<=0:
		dead=true
		destroyed.emit(self)
		queue_free()

func _draw():
	var hull=Color("#78a66d") if team==0 else Color("#c06b59")
	if tank_style==1: hull=Color("#a77d50") if team==1 else Color("#7d9d9a")
	draw_set_transform(Vector2.ZERO,aim.angle()+PI/2)
	draw_rect(Rect2(-27,-32,54,64),Color("#141916"),true)
	draw_rect(Rect2(-21,-28,42,56),hull,true)
	draw_rect(Rect2(-15,-18,30,36),hull.lightened(0.13),true)
	draw_rect(Rect2(-6,-54,12,40),Color("#303a30"),true)
	draw_circle(Vector2.ZERO,16,hull.darkened(0.15))
	draw_circle(Vector2.ZERO,9,hull.lightened(0.18))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-29,-47,58,6),Color("#161b17"),true)
	draw_rect(Rect2(-29,-47,58.0*clampf(float(hp)/float(max_hp),0,1),6),Color("#8de18b") if team==0 else Color("#ef8b70"),true)
