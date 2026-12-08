extends Node2D

const TankScript = preload("res://tank.gd")
var player: Tank
var enemies: Array[Tank] = []
var kills := 0
var wave := 1
var paused := false
var game_over := false
var touch_vec := Vector2.ZERO
var held_directions: Dictionary = {}
var fire_held := false
var status_label: Label
var hp_label: Label
var wave_label: Label
var pause_button: Button
var overlay: ColorRect
var overlay_title: Label
var overlay_sub: Label
var arena_rect := Rect2(48, 70, 1184, 600)

func _ready():
	randomize()
	_make_arena()
	_spawn_player()
	_make_hud()
	_start_wave()

func _process(_delta):
	if not is_instance_valid(player): return
	if not paused and not game_over:
		player.touch_move = touch_vec
		var nearest: Tank
		var best := INF
		for e in enemies:
			if is_instance_valid(e) and not e.is_queued_for_deletion():
				var d = player.global_position.distance_to(e.global_position)
				if d < best:
					best = d
					nearest = e
		if nearest:
			player.touch_aim = (nearest.global_position - player.global_position).normalized()
		if fire_held:
			player.fire_requested = true
		else:
			player.touch_aim = Vector2.ZERO
		hp_label.text = "ARMOR  %d / 100" % max(0, player.hp)
		status_label.text = "ELIMINATIONS  %d" % kills
		wave_label.text = "SECTOR %02d   •   %d HOSTILES" % [wave, enemies.size()]

func _make_arena():
	var bg = ColorRect.new()
	bg.color = Color("#252e2b")
	bg.position = Vector2.ZERO
	bg.size = Vector2(1280,720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	# Subtle battlefield grid
	var grid = Node2D.new()
	grid.set_script(null)
	add_child(grid)
	for x in range(0,1280,80):
		var line = Line2D.new()
		line.points = PackedVector2Array([Vector2(x,0),Vector2(x,720)])
		line.default_color = Color("#303a35")
		line.width = 1
		grid.add_child(line)
	for y in range(0,720,80):
		var line = Line2D.new()
		line.points = PackedVector2Array([Vector2(0,y),Vector2(1280,y)])
		line.default_color = Color("#303a35")
		line.width = 1
		grid.add_child(line)
	# Solid, collidable cover; keep deployment lanes open.
	var blocks = [
		Rect2(280,160,100,70), Rect2(480,330,130,60), Rect2(830,150,90,110),
		Rect2(970,420,130,65), Rect2(180,430,115,75), Rect2(690,500,90,55),
		Rect2(570,120,70,65), Rect2(380,520,75,60)
	]
	for r in blocks:
		var body = StaticBody2D.new()
		body.position = r.position + r.size/2
		var shape = RectangleShape2D.new()
		shape.size = r.size
		var cs = CollisionShape2D.new()
		cs.shape = shape
		body.add_child(cs)
		add_child(body)
		var art = ColorRect.new()
		art.position = r.position
		art.size = r.size
		art.color = Color("#59645a")
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
		var edge = ColorRect.new()
		edge.position = Vector2(r.position.x,r.position.y)
		edge.size = Vector2(r.size.x,4)
		edge.color = Color("#89917d")
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(edge)

func _spawn_player():
	player = TankScript.new()
	player.player_controlled = true
	player.team = 0
	player.position = Vector2(640,610)
	player.arena = arena_rect
	player.hp = 100
	player.move_speed = 205
	player.reload_time = 0.62
	add_child(player)
	player.destroyed.connect(_game_over)

func _start_wave():
	var count = mini(4 + wave, 8)
	for i in range(count):
		_spawn_enemy(i)

func _spawn_enemy(index:int):
	if game_over: return
	var e = TankScript.new()
	e.team = 1
	e.player_controlled = false
	e.target = player
	e.arena = arena_rect
	var lanes = [Vector2(140,130),Vector2(380,110),Vector2(650,105),Vector2(930,115),Vector2(1130,180),Vector2(1080,330),Vector2(150,300),Vector2(900,550)]
	e.position = lanes[index % lanes.size()]
	# Mix light scouts and tougher heavies.
	if (index + wave) % 3 == 0:
		e.hp = 145
		e.move_speed = 105
		e.reload_time = 1.15
		e.tank_style = 1
	else:
		e.hp = 80 + wave*3
		e.move_speed = 125 + min(wave*2,25)
		e.reload_time = 1.0
	e.destroyed.connect(_enemy_destroyed)
	add_child(e)
	enemies.append(e)

func _enemy_destroyed(tank):
	enemies.erase(tank)
	kills += 1
	if enemies.is_empty() and not game_over:
		wave += 1
		_show_wave_banner()
		_start_wave()

func _game_over(_tank):
	game_over = true
	touch_vec = Vector2.ZERO
	_show_overlay("TANK DISABLED", "Final score: %d  •  Sector %d" % [kills,wave], "REDEPLOY")
	get_tree().paused = true

func _show_wave_banner():
	if is_instance_valid(overlay):
		overlay.visible = true
		overlay_title.text = "SECTOR %02d CLEARED" % (wave-1)
		overlay_sub.text = "Reinforcements inbound"
		await get_tree().create_timer(1.0).timeout
		if not game_over: overlay.visible = false

func _make_hud():
	var layer = CanvasLayer.new()
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var top = Panel.new()
	top.position = Vector2(24,18)
	top.size = Vector2(1232,58)
	top.add_theme_stylebox_override("panel",_style("#111916","#45534a",14,0.92))
	layer.add_child(top)
	var brand = _label("TANK FRONTIER",22,"#e8eee7")
	brand.position=Vector2(20,10); brand.size=Vector2(260,38); top.add_child(brand)
	wave_label=_label("SECTOR 01",16,"#a9c5a9")
	wave_label.position=Vector2(330,13); wave_label.size=Vector2(360,32); top.add_child(wave_label)
	status_label=_label("ELIMINATIONS  0",16,"#f0c77b")
	status_label.position=Vector2(750,13); status_label.size=Vector2(260,32); top.add_child(status_label)
	hp_label=_label("ARMOR 100 / 100",16,"#9be0a1")
	hp_label.position=Vector2(1000,13); hp_label.size=Vector2(210,32); top.add_child(hp_label)
	pause_button=_button("Ⅱ",Vector2(68,54),Vector2(1180,82))
	layer.add_child(pause_button)
	pause_button.pressed.connect(_toggle_pause)
	# Touch-friendly D-pad and firing action.
	var dpad=Panel.new()
	dpad.position=Vector2(28,505); dpad.size=Vector2(238,188)
	dpad.add_theme_stylebox_override("panel",_style("#111916","#39463d",24,0.78))
	layer.add_child(dpad)
	_add_hold_button(dpad,"▲",Vector2(82,12),Vector2(70,54),Vector2.UP)
	_add_hold_button(dpad,"◀",Vector2(14,72),Vector2(70,54),Vector2.LEFT)
	_add_hold_button(dpad,"▼",Vector2(82,126),Vector2(70,54),Vector2.DOWN)
	_add_hold_button(dpad,"▶",Vector2(154,72),Vector2(70,54),Vector2.RIGHT)
	var fire=_button("FIRE",Vector2(142,112),Vector2(1090,566))
	fire.add_theme_font_size_override("font_size",24)
	fire.add_theme_color_override("font_color",Color("#241b0b"))
	fire.add_theme_stylebox_override("normal",_style("#f2c56c","#ffe0a0",24,1))
	fire.add_theme_stylebox_override("hover",_style("#ffda8b","#fff0c8",24,1))
	layer.add_child(fire)
	fire.button_down.connect(func(): fire_held=true)
	fire.button_up.connect(func(): fire_held=false)
	fire.mouse_exited.connect(func(): if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): fire_held=false)
	overlay=ColorRect.new()
	overlay.position=Vector2(0,0); overlay.size=Vector2(1280,720)
	overlay.color=Color(0,0,0,0.68); overlay.visible=false
	layer.add_child(overlay)
	var panel=Panel.new(); panel.position=Vector2(390,230); panel.size=Vector2(500,260)
	panel.add_theme_stylebox_override("panel",_style("#151d19","#596b5b",24,1)); overlay.add_child(panel)
	overlay_title=_label("PAUSED",30,"#f0f3ed"); overlay_title.position=Vector2(30,34); overlay_title.size=Vector2(440,54); overlay_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; panel.add_child(overlay_title)
	overlay_sub=_label("Battle paused",17,"#b8c5b8"); overlay_sub.position=Vector2(30,98); overlay_sub.size=Vector2(440,44); overlay_sub.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; panel.add_child(overlay_sub)
	var resume=_button("CONTINUE",Vector2(220,58),Vector2(140,174)); panel.add_child(resume)
	resume.pressed.connect(func():
		if game_over: get_tree().reload_current_scene()
		else: _toggle_pause()
	)

func _add_hold_button(parent:Control,caption:String,pos:Vector2,size:Vector2,dir:Vector2):
	var b=_button(caption,size,pos)
	b.add_theme_font_size_override("font_size",24)
	parent.add_child(b)
	var key = "%s_%s" % [caption, pos]
	b.button_down.connect(func(): held_directions[key]=dir; _refresh_touch_vector())
	b.button_up.connect(func(): held_directions.erase(key); _refresh_touch_vector())
	b.mouse_exited.connect(func(): if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): held_directions.erase(key); _refresh_touch_vector())

func _refresh_touch_vector():
	touch_vec=Vector2.ZERO
	for direction in held_directions.values():
		touch_vec+=direction
	if touch_vec.length()>1.0: touch_vec=touch_vec.normalized()

func _fire():
	if is_instance_valid(player) and not paused and not game_over:
		player.fire_requested=true

func _toggle_pause():
	if game_over: return
	paused=not paused
	get_tree().paused=paused
	overlay.visible=paused
	overlay_title.text="PAUSED"
	overlay_sub.text="Take a breath. Battle is frozen."
	pause_button.text="▶" if paused else "Ⅱ"

func _show_overlay(title:String,subtitle:String,button_text:String):
	get_tree().paused=false
	paused=false
	overlay.visible=true
	overlay_title.text=title
	overlay_sub.text=subtitle
	for child in overlay.get_children():
		if child is Panel:
			for c in child.get_children():
				if c is Button: c.text=button_text

func _label(text_value:String,size:int,color:String)->Label:
	var l=Label.new()
	l.text=text_value
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color(color))
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return l

func _button(caption:String,size:Vector2,pos:Vector2)->Button:
	var b=Button.new()
	b.text=caption; b.size=size; b.position=pos
	b.add_theme_font_size_override("font_size",19)
	b.add_theme_color_override("font_color",Color("#eaf0e8"))
	b.add_theme_stylebox_override("normal",_style("#26332b","#526353",18,1))
	b.add_theme_stylebox_override("hover",_style("#39483b","#8ba08a",18,1))
	b.add_theme_stylebox_override("pressed",_style("#18211b","#b0c5a8",18,1))
	return b

func _style(fill:String,border:String,radius:int,alpha:float)->StyleBoxFlat:
	var s=StyleBoxFlat.new()
	s.bg_color=Color(fill); s.bg_color.a=alpha
	s.border_color=Color(border)
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left=12; s.content_margin_right=12
	s.content_margin_top=8; s.content_margin_bottom=8
	return s
