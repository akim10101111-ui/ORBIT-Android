extends Node3D

const TankScript = preload("res://tank.gd")
var player: Tank
var enemies: Array[Tank] = []
var kills := 0
var wave := 1
var paused := false
var game_over := false
var move_vector := Vector2.ZERO
var held_directions: Dictionary = {}
var aim_yaw_offset := 0.0
var camera: Camera3D
var status_label: Label
var hp_label: Label
var health_fill: ColorRect
var wave_label: Label
var target_label: Label
var pause_button: Button
var overlay: ColorRect
var overlay_title: Label
var overlay_sub: Label
var fire_held := false

func _ready() -> void:
	randomize()
	_make_environment()
	_make_arena()
	_spawn_player()
	_make_camera()
	_make_hud()
	_start_wave()

func _process(delta: float) -> void:
	if not is_instance_valid(player) or game_over:
		return
	if not paused:
		player.set_move_input(move_vector)
		var nearest: Tank
		var best := INF
		for enemy in enemies:
			if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
				var distance := player.global_position.distance_to(enemy.global_position)
				if distance < best:
					best = distance
					nearest = enemy
		if nearest:
			var direction := nearest.global_position - player.global_position
			direction.y = 0
			player.set_aim_direction(direction.normalized().rotated(Vector3.UP, aim_yaw_offset))
			target_label.text = "TARGET  •  %s  •  %dm" % [nearest.tank_name, int(best)]
		else:
			target_label.text = "NO HOSTILE CONTACT"
		if fire_held:
			player.request_fire()
		hp_label.text = "HULL  %d / %d" % [player.hp, player.max_hp]
		if is_instance_valid(health_fill):
			health_fill.size.x = 276.0 * float(player.hp) / float(player.max_hp)
			health_fill.color = Color("#8dbe83") if player.hp > player.max_hp * 0.5 else (Color("#d6aa59") if player.hp > player.max_hp * 0.25 else Color("#d36e5c"))
		status_label.text = "DESTROYED  %02d" % kills
		wave_label.text = "OPERATION  %02d     HOSTILES  %02d" % [wave, enemies.size()]
	_update_camera(delta)

func _input(event: InputEvent) -> void:
	if paused or game_over:
		return
	var size := get_viewport().get_visible_rect().size
	if event is InputEventScreenDrag and event.position.x > size.x * 0.56 and event.position.y < size.y - 185.0:
		aim_yaw_offset = clampf(aim_yaw_offset - event.relative.x * 0.0065, -1.35, 1.35)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		aim_yaw_offset = clampf(aim_yaw_offset - event.relative.x * 0.0045, -1.35, 1.35)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_toggle_pause()

func _make_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#263b4a")
	sky_mat.sky_horizon_color = Color("#c2a982")
	sky_mat.ground_bottom_color = Color("#242d2a")
	sky_mat.ground_horizon_color = Color("#8a8067")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9aa58d")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("#9b9b84")
	env.fog_density = 0.0018
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("#ffe4b9")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 100.0
	add_child(sun)

func _make_arena() -> void:
	var floor_body := StaticBody3D.new()
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(156, 0.5, 156)
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.28
	floor_body.add_child(floor_collision)
	add_child(floor_body)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(156, 156)
	ground.mesh = plane
	ground.position.y = -0.04
	ground.material_override = _mat("#77745c", 1.0)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)

	_add_flat(Vector3(0, -0.005, 0), Vector3(13, 0.05, 150), "#55584f")
	_add_flat(Vector3(-31, -0.005, 0), Vector3(5.5, 0.05, 150), "#696754")
	_add_flat(Vector3(32, -0.005, 0), Vector3(5.5, 0.05, 150), "#696754")
	for z in range(-65, 66, 14):
		_add_flat(Vector3(0, 0.04, float(z)), Vector3(0.28, 0.035, 5.2), "#b39b6d")

	# Ruined industrial blocks and hard cover form multiple combat lanes.
	_add_building(Vector3(-28, 2.4, -26), Vector3(16, 5, 12), "#686c61")
	_add_building(Vector3(30, 2.1, -35), Vector3(13, 4.2, 15), "#77715f")
	_add_building(Vector3(-38, 1.9, 28), Vector3(12, 3.8, 15), "#696c61")
	_add_building(Vector3(38, 2.4, 30), Vector3(17, 4.8, 12), "#66695f")
	_add_cover(Vector3(-9, 0.7, -39), Vector3(10, 1.4, 2), "#777d70")
	_add_cover(Vector3(12, 0.65, -12), Vector3(8, 1.3, 2), "#777d70")
	_add_cover(Vector3(-13, 0.6, 14), Vector3(8, 1.2, 2), "#78796a")
	_add_cover(Vector3(16, 0.7, 42), Vector3(11, 1.4, 2), "#777d70")
	_add_cover(Vector3(-53, 0.8, -4), Vector3(2, 1.6, 11), "#6d756b")
	_add_cover(Vector3(53, 0.8, 2), Vector3(2, 1.6, 11), "#6d756b")
	_add_cover(Vector3(0, 0.55, -57), Vector3(14, 1.1, 2), "#767b70")
	_add_cover(Vector3(0, 0.55, 56), Vector3(14, 1.1, 2), "#777b70")
	_add_container(Vector3(-49, 1.3, -35), Color("#8a604b"))
	_add_container(Vector3(49, 1.3, 38), Color("#526b70"))
	_add_container(Vector3(50, 1.3, -42), Color("#8a7651"))
	_add_container(Vector3(-49, 1.3, 43), Color("#667453"))
	for row in range(3):
		_add_cover(Vector3(-4 + row * 2, 0.45, 28), Vector3(1.9, 0.9, 1.1), "#92866c")
	for i in range(18):
		var a := randf() * TAU
		var d := randf_range(42, 66)
		var rock := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = randf_range(0.6, 1.4)
		sphere.height = sphere.radius * 1.25
		rock.mesh = sphere
		rock.position = Vector3(cos(a) * d, sphere.radius * 0.22, sin(a) * d)
		rock.scale = Vector3(randf_range(1, 1.8), 0.65, randf_range(0.8, 1.5))
		rock.material_override = _mat("#716f5d", 1.0)
		add_child(rock)
	for pos in [Vector3(-61, 0, -58), Vector3(61, 0, -58), Vector3(-61, 0, 58), Vector3(61, 0, 58)]:
		_add_watchtower(pos)
	_add_cover(Vector3(0, 0.9, -73), Vector3(145, 1.8, 2), "#595f56")
	_add_cover(Vector3(0, 0.9, 73), Vector3(145, 1.8, 2), "#595f56")
	_add_cover(Vector3(-73, 0.9, 0), Vector3(2, 1.8, 145), "#595f56")
	_add_cover(Vector3(73, 0.9, 0), Vector3(2, 1.8, 145), "#595f56")

func _add_building(pos: Vector3, size: Vector3, color: String) -> void:
	_add_static_box(pos, size, color)
	_add_mesh(pos + Vector3(0, size.y * 0.52, 0), Vector3(size.x + 0.5, 0.18, size.z + 0.5), "#3c4540")
	for i in range(3):
		var x := pos.x - size.x * 0.32 + float(i) * size.x * 0.32
		_add_mesh(Vector3(x, 1.6, pos.z - size.z * 0.5 - 0.04), Vector3(2.2, 1.1, 0.12), "#262f2d")

func _add_cover(pos: Vector3, size: Vector3, color: String) -> void:
	_add_static_box(pos, size, color)
	_add_mesh(pos + Vector3(0, size.y * 0.5 + 0.05, 0), Vector3(size.x + 0.12, 0.1, size.z + 0.12), "#99917a")

func _add_container(pos: Vector3, color: Color) -> void:
	_add_static_box(pos, Vector3(8.5, 2.6, 3.1), color.to_html(false))
	var ribs := _mat(color.lightened(0.17), 0.86)
	for side in [-1.0, 1.0]:
		for i in range(17):
			var z := -1.45 + float(i) * 0.18
			_add_mesh(pos + Vector3(side * 4.29, 0, z), Vector3(0.08, 2.42, 0.07), "#d0b38b" if color.r > 0.45 else "#899d9a", ribs)

func _add_watchtower(pos: Vector3) -> void:
	_add_static_box(pos + Vector3(0, 3.2, 0), Vector3(0.45, 6.4, 0.45), "#514d40")
	_add_static_box(pos + Vector3(0, 6.4, 0), Vector3(2.8, 0.45, 2.8), "#767461")
	_add_mesh(pos + Vector3(0, 6.7, 0), Vector3(2.2, 0.18, 2.2), "#343d39")

func _add_flat(pos: Vector3, size: Vector3, color: String) -> void:
	_add_mesh(pos, size, color)

func _add_mesh(pos: Vector3, size: Vector3, color: String, mat: Material = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = mat if mat else _mat(color, 0.92)
	add_child(instance)
	return instance

func _add_static_box(pos: Vector3, size: Vector3, color: String) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _mat(color, 0.92)
	body.add_child(mesh)
	add_child(body)

func _mat(color: Variant, roughness: float = 0.82) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color if color is Color else Color(String(color))
	material.roughness = roughness
	return material

func _spawn_player() -> void:
	player = TankScript.new()
	player.player_controlled = true
	player.team = 0
	player.tank_name = "M-01 VANGUARD"
	player.tank_style = 0
	player.hp = 780
	player.max_hp = 780
	player.move_speed = 12.5
	player.reload_time = 0.82
	player.shot_damage = 145
	player.position = Vector3(0, 0, 45)
	player.destroyed.connect(_on_player_destroyed)
	add_child(player)

func _start_wave() -> void:
	var positions := [Vector3(-40, 0, -44), Vector3(0, 0, -50), Vector3(40, 0, -44), Vector3(-53, 0, 0), Vector3(53, 0, 0), Vector3(-35, 0, -8), Vector3(35, 0, -8)]
	for i in range(mini(3 + wave, 7)):
		_spawn_enemy(i, positions[i])

func _spawn_enemy(index: int, pos: Vector3) -> void:
	if game_over:
		return
	var enemy: Tank = TankScript.new()
	enemy.team = 1
	enemy.target = player
	enemy.position = pos
	enemy.tank_style = index % 3
	enemy.tank_name = ["T-34 SCOUT", "KV-2 HEAVY", "SU-76 HUNTER"][index % 3]
	if enemy.tank_style == 0:
		enemy.hp = 390 + wave * 20
		enemy.move_speed = 10.4
		enemy.reload_time = 1.35
		enemy.shot_damage = 70
	elif enemy.tank_style == 1:
		enemy.hp = 680 + wave * 28
		enemy.move_speed = 7.0
		enemy.reload_time = 2.0
		enemy.shot_damage = 115
	else:
		enemy.hp = 480 + wave * 24
		enemy.move_speed = 8.6
		enemy.reload_time = 1.65
		enemy.shot_damage = 92
	enemy.max_hp = enemy.hp
	enemy.destroyed.connect(_on_enemy_destroyed)
	add_child(enemy)
	enemies.append(enemy)

func _on_enemy_destroyed(tank: Tank) -> void:
	enemies.erase(tank)
	kills += 1
	if enemies.is_empty() and not game_over:
		_wave_cleared()

func _wave_cleared() -> void:
	wave += 1
	target_label.text = "SECTOR SECURED  •  REINFORCEMENTS INBOUND"
	await get_tree().create_timer(2.0).timeout
	if not game_over and not paused:
		_start_wave()

func _on_player_destroyed(_tank: Tank) -> void:
	game_over = true
	fire_held = false
	move_vector = Vector2.ZERO
	get_tree().paused = true
	_show_overlay("TANK DESTROYED", "Combat score %d   •   Operation %02d" % [kills, wave], "REDEPLOY")

func _make_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 62
	camera.near = 0.12
	camera.far = 220
	add_child(camera)
	camera.global_position = Vector3(0, 10, 59)
	camera.look_at(player.global_position + Vector3(0, 1, 0), Vector3.UP)

func _update_camera(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(camera):
		return
	var forward := Vector3(sin(player.rotation.y), 0, -cos(player.rotation.y))
	var desired := player.global_position - forward * 13.5 + Vector3(0, 8.2, 0)
	camera.global_position = camera.global_position.lerp(desired, clampf(delta * 4.8, 0, 1))
	camera.look_at(player.global_position + Vector3(0, 1.2, 0) + forward * 2.3, Vector3.UP)

func _make_hud() -> void:
	var layer := CanvasLayer.new()
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var top := _panel(root, Vector2(22, 18), Vector2(860, 66), "#121a1d", "#728078")
	var brand := _label("TANK FRONTIER", 22, "#f1ead8")
	brand.position = Vector2(18, 4)
	brand.size = Vector2(235, 28)
	top.add_child(brand)
	var sub := _label("ARMORED COMBAT  /  TRAINING GROUNDS", 10, "#9fa99e")
	sub.position = Vector2(19, 34)
	sub.size = Vector2(270, 20)
	top.add_child(sub)
	wave_label = _label("OPERATION 01", 15, "#e4c78c")
	wave_label.position = Vector2(300, 17)
	wave_label.size = Vector2(260, 32)
	top.add_child(wave_label)
	status_label = _label("DESTROYED 00", 15, "#e6e9df")
	status_label.position = Vector2(585, 17)
	status_label.size = Vector2(220, 32)
	top.add_child(status_label)
	var hp_panel := _panel(root, Vector2(22, 96), Vector2(310, 60), "#121a1d", "#56645e")
	hp_label = _label("HULL 780 / 780", 16, "#9dd59b")
	hp_label.position = Vector2(16, 8)
	hp_label.size = Vector2(270, 24)
	hp_panel.add_child(hp_label)
	var bar_bg := ColorRect.new()
	bar_bg.position = Vector2(16, 38)
	bar_bg.size = Vector2(276, 7)
	bar_bg.color = Color("#333b36")
	hp_panel.add_child(bar_bg)
	health_fill = ColorRect.new()
	health_fill.size = Vector2(276, 7)
	health_fill.color = Color("#8dbe83")
	bar_bg.add_child(health_fill)
	target_label = _label("NO HOSTILE CONTACT", 13, "#f0d7a4")
	target_label.position = Vector2(24, 166)
	target_label.size = Vector2(390, 28)
	root.add_child(target_label)
	pause_button = _button(root, "Ⅱ", Vector2(1120, 20), Vector2(130, 58), "#29332f")
	pause_button.add_theme_font_size_override("font_size", 25)
	pause_button.pressed.connect(_toggle_pause)

	var pad := _panel(root, Vector2(25, 505), Vector2(240, 190), "#101719", "#718078")
	_add_direction(pad, "▲", Vector2(84, 8), Vector2(70, 52), Vector2(0, -1))
	_add_direction(pad, "◀", Vector2(10, 68), Vector2(70, 52), Vector2(-1, 0))
	_add_direction(pad, "▼", Vector2(84, 128), Vector2(70, 52), Vector2(0, 1))
	_add_direction(pad, "▶", Vector2(158, 68), Vector2(70, 52), Vector2(1, 0))
	var fire := _button(root, "FIRE", Vector2(1080, 552), Vector2(170, 140), "#d39a45")
	fire.add_theme_font_size_override("font_size", 26)
	fire.add_theme_color_override("font_color", Color("#201b13"))
	fire.button_down.connect(func(): fire_held = true)
	fire.button_up.connect(func(): fire_held = false)
	var hint := _label("DRAG RIGHT SIDE TO AIM", 11, "#d4d0bd")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.position = Vector2(780, 674)
	hint.size = Vector2(280, 22)
	root.add_child(hint)

	overlay = ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.04, 0.04, 0.78)
	overlay.visible = false
	root.add_child(overlay)
	var modal := _panel(overlay, Vector2(390, 218), Vector2(500, 285), "#131c1f", "#a38d65")
	overlay_title = _label("PAUSED", 30, "#f2ead8")
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_title.position = Vector2(24, 35)
	overlay_title.size = Vector2(452, 54)
	modal.add_child(overlay_title)
	overlay_sub = _label("Battle systems on hold", 15, "#b7c0b4")
	overlay_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_sub.position = Vector2(24, 105)
	overlay_sub.size = Vector2(452, 40)
	modal.add_child(overlay_sub)
	var action := _button(modal, "CONTINUE", Vector2(115, 190), Vector2(270, 58), "#b88a4e")
	action.add_theme_color_override("font_color", Color("#201a12"))
	action.pressed.connect(func():
		if game_over:
			get_tree().paused = false
			get_tree().reload_current_scene()
		else:
			_toggle_pause()
	)

func _add_direction(parent: Control, caption: String, pos: Vector2, size: Vector2, direction: Vector2) -> void:
	var button := _button(parent, caption, pos, size, "#3a4640")
	button.add_theme_font_size_override("font_size", 22)
	var key := "%s_%s" % [caption, pos]
	button.button_down.connect(func():
		held_directions[key] = direction
		_refresh_move()
	)
	button.button_up.connect(func():
		held_directions.erase(key)
		_refresh_move()
	)
	button.mouse_exited.connect(func():
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			held_directions.erase(key)
			_refresh_move()
	)

func _refresh_move() -> void:
	move_vector = Vector2.ZERO
	for direction in held_directions.values():
		move_vector += direction
	move_vector = move_vector.limit_length(1.0)

func _toggle_pause() -> void:
	if game_over:
		return
	paused = not paused
	get_tree().paused = paused
	overlay.visible = paused
	overlay_title.text = "PAUSED"
	overlay_sub.text = "Battle systems on hold"
	pause_button.text = "▶" if paused else "Ⅱ"

func _show_overlay(title: String, subtitle: String, action_text: String) -> void:
	overlay.visible = true
	overlay_title.text = title
	overlay_sub.text = subtitle
	for child in overlay.get_children():
		if child is Panel:
			for item in child.get_children():
				if item is Button:
					item.text = action_text

func _panel(parent: Control, pos: Vector2, size: Vector2, fill: String, border: String) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(fill)
	style.border_color = Color(border)
	style.set_border_width_all(1)
	style.set_corner_radius_all(13)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel

func _label(text_value: String, font_size: int, color: String) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(color))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

func _button(parent: Control, caption: String, pos: Vector2, size: Vector2, fill: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = pos
	button.size = size
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color("#edf0e7"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(fill)
	normal.border_color = Color("#718078")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(16)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(fill).lightened(0.12)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(fill).darkened(0.18)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	parent.add_child(button)
	return button
