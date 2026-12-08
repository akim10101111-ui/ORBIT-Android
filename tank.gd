extends CharacterBody2D
class_name Tank

signal destroyed(tank)

@export var player_controlled := false
@export var team := 0
@export var hp := 100
@export var move_speed := 190.0
@export var reload_time := 0.8
var reload := 0.0
var aim := Vector2.UP
var target: Node2D
var touch_move := Vector2.ZERO
var touch_aim := Vector2.ZERO
var fire_requested := false
var arena := Rect2(40, 40, 1200, 640)

func _ready():
    collision_layer = 1
    collision_mask = 1
    var c := CollisionShape2D.new()
    var s := RectangleShape2D.new()
    s.size = Vector2(48, 62)
    c.shape = s
    add_child(c)

func _physics_process(delta):
    reload = maxf(0.0, reload-delta)
    if player_controlled:
        var v := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
        if touch_move.length() > 0.1: v = touch_move
        velocity = v * move_speed
        if v.length() > 0.1: aim = v.normalized()
        if touch_aim.length() > 0.1: aim = touch_aim.normalized()
        if Input.is_action_just_pressed("ui_accept"): fire_requested = true
    else:
        if is_instance_valid(target):
            var to_target := target.global_position-global_position
            if to_target.length() > 260:
                velocity = to_target.normalized()*move_speed*0.52
            else:
                velocity = Vector2.ZERO
            if to_target.length() > 1: aim = to_target.normalized()
            if reload <= 0 and to_target.length() < 620:
                shoot()
    move_and_slide()
    global_position.x = clampf(global_position.x, arena.position.x, arena.end.x)
    global_position.y = clampf(global_position.y, arena.position.y, arena.end.y)
    if fire_requested:
        shoot()
        fire_requested = false
    queue_redraw()

func shoot():
    if reload > 0 or aim.length() < 0.1: return
    reload = reload_time
    var shell := Shell.new()
    shell.global_position = global_position + aim*38
    shell.direction = aim
    shell.team = team
    get_tree().current_scene.add_child(shell)

func take_hit(damage):
    hp -= damage
    if hp <= 0:
        destroyed.emit(self)
        queue_free()

func _draw():
    var hull_color = Color("#477b48") if team == 0 else Color("#a64f42")
    draw_set_transform(Vector2.ZERO, aim.angle()+PI/2)
    draw_rect(Rect2(-25,-32,50,64), Color("#1c241d"), true)
    draw_rect(Rect2(-20,-28,40,56), hull_color, true)
    draw_rect(Rect2(-14,-18,28,34), hull_color.lightened(0.12), true)
    draw_rect(Rect2(-5,-52,10,37), Color("#333b31"), true)
    draw_circle(Vector2.ZERO, 15, hull_color.darkened(0.15))
    draw_circle(Vector2.ZERO, 9, hull_color.lightened(0.18))
    draw_set_transform(Vector2.ZERO)
    draw_rect(Rect2(-28,-48,56,6), Color("#262626"), true)
    draw_rect(Rect2(-28,-48,56.0*maxf(0,hp)/100.0,6), Color("#69d16e"), true)
