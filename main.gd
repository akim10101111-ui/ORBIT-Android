extends Node2D
const TankScript = preload("res://tank.gd")
const ShellScript = preload("res://shell.gd")
var player
var enemies=[]
var score=0
var status: Label
var touch_vec=Vector2.ZERO

func _ready():
    randomize()
    _make_arena()
    player=TankScript.new()
    player.player_controlled=true
    player.team=0
    player.position=Vector2(640,570)
    player.arena=Rect2(48,48,1184,624)
    add_child(player)
    player.destroyed.connect(_game_over)
    for i in range(5): _spawn_enemy()
    _make_hud()

func _process(_delta):
    if is_instance_valid(player):
        player.touch_move=touch_vec
        var nearest=null
        var dist=INF
        for e in enemies:
            if is_instance_valid(e):
                var d=player.global_position.distance_to(e.global_position)
                if d<dist: dist=d; nearest=e
        if nearest: player.touch_aim=(nearest.global_position-player.global_position).normalized()
    if is_instance_valid(status):
        status.text="TANK FRONTIER     HP %d     DESTROYED %d/5" % [player.hp,score]

func _make_arena():
    var bg=ColorRect.new()
    bg.color=Color("#77715b")
    bg.position=Vector2.ZERO
    bg.size=Vector2(1280,720)
    add_child(bg)
    var grid=Node2D.new()
    add_child(grid)
    for x in range(0,1280,80):
        grid.draw.connect(func(): pass)
    for i in range(28):
        var obstacle=ColorRect.new()
        obstacle.color=Color("#514d40")
        obstacle.size=Vector2(randf_range(36,80),randf_range(32,70))
        obstacle.position=Vector2(randf_range(80,1150),randf_range(80,620))
        add_child(obstacle)

func _spawn_enemy():
    var e=TankScript.new()
    e.team=1
    e.player_controlled=false
    e.position=Vector2(randf_range(160,1120),randf_range(100,300))
    e.arena=Rect2(48,48,1184,624)
    e.target=player
    e.destroyed.connect(_enemy_destroyed)
    add_child(e)
    enemies.append(e)

func _enemy_destroyed(_tank):
    score+=1
    if score<5: _spawn_enemy()

func _game_over(_tank):
    status.text="TANK DESTROYED — tap RESTART"
    var b=get_node_or_null("Restart")
    if b: b.visible=true

func _make_hud():
    status=Label.new()
    status.position=Vector2(24,18)
    status.add_theme_font_size_override("font_size",25)
    status.add_theme_color_override("font_color",Color.WHITE)
    add_child(status)
    var fire=Button.new()
    fire.text="FIRE"
    fire.size=Vector2(130,100)
    fire.position=Vector2(1100,570)
    fire.add_theme_font_size_override("font_size",26)
    fire.pressed.connect(func(): if is_instance_valid(player): player.fire_requested=true)
    add_child(fire)
    var restart=Button.new()
    restart.name="Restart"
    restart.text="RESTART"
    restart.size=Vector2(160,70)
    restart.position=Vector2(560,320)
    restart.visible=false
    restart.pressed.connect(func(): get_tree().reload_current_scene())
    add_child(restart)
    var up=Button.new(); up.text="▲"; up.position=Vector2(110,545); up.size=Vector2(70,60)
    var down=Button.new(); down.text="▼"; down.position=Vector2(110,625); down.size=Vector2(70,60)
    var left=Button.new(); left.text="◀"; left.position=Vector2(35,585); left.size=Vector2(70,60)
    var right=Button.new(); right.text="▶"; right.position=Vector2(185,585); right.size=Vector2(70,60)
    for b in [up,down,left,right]:
        add_child(b)
    up.button_down.connect(func(): touch_vec=Vector2(0,-1))
    up.button_up.connect(func(): touch_vec=Vector2.ZERO)
    down.button_down.connect(func(): touch_vec=Vector2(0,1))
    down.button_up.connect(func(): touch_vec=Vector2.ZERO)
    left.button_down.connect(func(): touch_vec=Vector2(-1,0))
    left.button_up.connect(func(): touch_vec=Vector2.ZERO)
    right.button_down.connect(func(): touch_vec=Vector2(1,0))
    right.button_up.connect(func(): touch_vec=Vector2.ZERO)
