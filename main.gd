extends Node3D

const TankScript = preload("res://tank.gd")
const RadarScript = preload("res://radar.gd")
const JoystickScript = preload("res://mobile_joystick.gd")
const TERRAIN_SURFACE_IDS := ["mud_forest", "muddy_tracks", "park_dirt", "park_sand", "pebble_ground_01", "pebbles", "raked_dirt", "red_dirt_mud_01", "red_laterite_soil_stones", "red_mud_stones", "red_sand", "river_small_rocks", "rock_ground", "rock_ground_02", "rock_path", "rocks_ground_01", "rocky_gravel", "rocky_trail"]
const TERRAIN_SURFACE_NAMES := ["ЛЕСНАЯ ГРЯЗЬ", "ГЛУБОКИЕ КОЛЕИ", "СУХАЯ ПОЧВА", "ПЕСОК", "МЕЛКАЯ ГАЛЬКА", "КАМЕННАЯ КРОШКА", "РЫХЛАЯ ЗЕМЛЯ", "КРАСНАЯ ГЛИНА", "ЛАТЕРИТ", "ГРЯЗЬ С КАМНЯМИ", "КРАСНЫЙ ПЕСОК", "РЕЧНАЯ ГАЛЬКА", "КАМЕННЫЙ ГРУНТ", "СКАЛЬНЫЙ ГРУНТ II", "КАМЕННАЯ ТРОПА", "ЩЕБЕНЬ", "ГРУБЫЙ ГРАВИЙ", "КАМЕНИСТАЯ ТРОПА"]
var arena_root: Node3D
var garage_root: Node3D
var joystick_control: Control
var player: Tank
var enemies: Array[Tank] = []
var allies: Array[Tank] = []
var player_destroyed := false
var battle_time := 0.0
var battle_timer_label: Label
var radar_control: Control
var kills := 0
var wave := 1
var paused := false
var game_over := false
var move_vector := Vector2.ZERO
var held_directions: Dictionary = {}
var aim_yaw_offset := 0.0
var aim_pitch_offset := 0.0
var camera: Camera3D
var status_label: Label
var hp_label: Label
var reload_label: Label
var repair_button: Button
var repair_used := false
var health_fill: ColorRect
var wave_label: Label
var target_label: Label
var pause_button: Button
var overlay: ColorRect
var overlay_title: Label
var overlay_sub: Label
var fire_held := false
var selected_ammo := 0
var ammo_buttons: Array[Button] = []
var in_garage := true
var credits := 2500
var experience := 0
var selected_tank := 0
var selected_map := 0
var selected_surface := 0
var terrain_texture_cache: Dictionary = {}
var map_choice_buttons: Array[Button] = []
var target_scan_timer := 0.0
var player_target_cache: Tank
var visible_contacts_cache: Array[Tank] = []
var engine_level := 0
var armor_level := 0
var gun_level := 0
var mission_claimed := false
var unlocked_tanks: Array[bool] = [true, false, false]
var ui_root: Control
var battle_ui: Control
var garage_screen: ColorRect
var garage_wallet: Label
var garage_info: Label
var engine_upgrade_button: Button
var armor_upgrade_button: Button
var gun_upgrade_button: Button
var garage_section_overlay: ColorRect
var tank_choice_buttons: Array[Button] = []
var capture_points: Array[Dictionary] = []
var capture_scores := [0, 0]
var capture_tick := 0.0
var capture_score_label: Label
var objective_finish := false
var loading_overlay: ColorRect
var loading_progress_fill: ColorRect
var loading_status: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_load_profile()
	_make_environment()
	_make_arena()
	_make_garage_environment()
	arena_root.visible = false
	_spawn_player()
	player.position = Vector3.ZERO
	_make_camera()
	_make_hud()
	_make_garage()
	in_garage = true
	paused = true
	garage_screen.visible = false
	get_tree().paused = true
	_show_hangar_loading()

func _show_hangar_loading() -> void:
	loading_overlay = ColorRect.new()
	loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.color = Color("#0b1113")
	loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	loading_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	ui_root.add_child(loading_overlay)
	var title := _label("TANK FRONTIER", 34, "#f0e9d8")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(280, 220)
	title.size = Vector2(720, 58)
	loading_overlay.add_child(title)
	var subtitle := _label("ПОДГОТОВКА АНГАРА  •  ЗАГРУЗКА ТЕХНИКИ  •  ИНИЦИАЛИЗАЦИЯ СИСТЕМ", 12, "#a9b5aa")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.position = Vector2(250, 286)
	subtitle.size = Vector2(780, 30)
	loading_overlay.add_child(subtitle)
	var bar := ColorRect.new()
	bar.position = Vector2(390, 350)
	bar.size = Vector2(500, 10)
	bar.color = Color("#293532")
	loading_overlay.add_child(bar)
	loading_progress_fill = ColorRect.new()
	loading_progress_fill.size = Vector2.ZERO
	loading_progress_fill.color = Color("#c1d77d")
	bar.add_child(loading_progress_fill)
	loading_status = _label("ПОДГОТОВКА КОМАНДНОГО ЦЕНТРА  •  0%", 11, "#d4c79f")
	loading_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_status.position = Vector2(350, 380)
	loading_status.size = Vector2(580, 24)
	loading_overlay.add_child(loading_status)
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_method(_set_loading_progress, 0.0, 1.0, 1.25)
	tween.tween_callback(_finish_hangar_loading)

func _finish_hangar_loading() -> void:
	if is_instance_valid(loading_overlay):
		loading_overlay.queue_free()
	loading_overlay = null
	garage_screen.visible = true
	get_tree().paused = true

func _process(delta: float) -> void:
	if in_garage and is_instance_valid(player) and not game_over:
		player.rotation.y += delta * 0.12
		_update_camera(delta)
	if game_over:
		return
	target_scan_timer = maxf(0.0, target_scan_timer - delta)
	var refresh_targets := target_scan_timer <= 0.0
	if refresh_targets:
		target_scan_timer = 0.2
	if not paused:
		battle_time += delta
		var living_team: Array[Tank] = []
		if is_instance_valid(player) and not player.dead:
			player.set_move_input(move_vector)
			living_team.append(player)
			if refresh_targets:
				player_target_cache = _nearest_tank(player, enemies)
			var nearest: Tank = player_target_cache if is_instance_valid(player_target_cache) and not player_target_cache.dead else null
			var aim_yaw := player.rotation.y + aim_yaw_offset
			var horizontal_scale := cos(aim_pitch_offset)
			var manual_aim := Vector3(sin(aim_yaw) * horizontal_scale, sin(aim_pitch_offset), -cos(aim_yaw) * horizontal_scale)
			player.set_aim_direction(manual_aim.normalized())
			if nearest:
				target_label.text = "ЦЕЛЬ  •  %s  •  %d м" % [nearest.tank_name, int(player.global_position.distance_to(nearest.global_position))]
			else:
				target_label.text = "НЕТ КОНТАКТА  •  ПОЗИЦИЯ НЕ ОБНАРУЖЕНА"
			if fire_held:
				player.ammo_type = selected_ammo
				player.request_fire()
			if is_instance_valid(reload_label):
				reload_label.text = "ГОТОВ К ВЫСТРЕЛУ" if player.reload <= 0.0 else "ПЕРЕЗАРЯДКА  %.1f с" % player.reload
				reload_label.add_theme_color_override("font_color", Color("#a8d59b") if player.reload <= 0.0 else Color("#e6c27b"))
			hp_label.text = "БРОНЯ  %d / %d" % [player.hp, player.max_hp]
			if is_instance_valid(health_fill):
				health_fill.size.x = 276.0 * float(player.hp) / float(player.max_hp)
				health_fill.color = Color("#8dbe83") if player.hp > player.max_hp * 0.5 else (Color("#d6aa59") if player.hp > player.max_hp * 0.25 else Color("#d36e5c"))
		else:
			hp_label.text = "МАШИНА УНИЧТОЖЕНА  •  НАБЛЮДЕНИЕ"
			health_fill.size.x = 0.0

		for ally in allies:
			if is_instance_valid(ally) and not ally.dead:
				living_team.append(ally)
				if refresh_targets:
					ally.target = _nearest_tank(ally, enemies)
		for enemy in enemies:
			if is_instance_valid(enemy) and not enemy.dead:
				if refresh_targets:
					enemy.target = _nearest_tank(enemy, living_team)

		status_label.text = "УНИЧТОЖЕНО  %02d" % kills
		wave_label.text = "СОЮЗНИКИ  %02d / 07     ПРОТИВНИКИ  %02d / 07" % [living_team.size(), enemies.size()]
		if is_instance_valid(battle_timer_label):
			var total_seconds := int(battle_time)
			battle_timer_label.text = "%02d:%02d" % [int(total_seconds / 60), total_seconds % 60]
		if radar_control and radar_control.has_method("set_units"):
			if refresh_targets:
				visible_contacts_cache.clear()
				if is_instance_valid(player) and not player.dead:
					for hostile in enemies:
						if not is_instance_valid(hostile) or hostile.dead or hostile.is_queued_for_deletion():
							continue
						var range_limit := 64.0 if hostile.velocity.length() < 1.0 else 82.0
						if player.global_position.distance_to(hostile.global_position) <= range_limit and _has_line_of_sight(player, hostile):
							visible_contacts_cache.append(hostile)
			radar_control.set_units(player if is_instance_valid(player) else null, allies, visible_contacts_cache)
		_update_capture_points(delta)
		if living_team.is_empty():
			_finish_battle(false)
	_update_camera(delta)

func _has_line_of_sight(source: Tank, candidate: Tank) -> bool:
	if not is_instance_valid(source) or not is_instance_valid(candidate):
		return false
	var origin := source.global_position + Vector3(0, 1.25, 0)
	var destination := candidate.global_position + Vector3(0, 1.15, 0)
	var query := PhysicsRayQueryParameters3D.create(origin, destination, 1)
	query.exclude = [source.get_rid()]
	query.collide_with_areas = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.get("collider") == candidate

func _nearest_tank(source: Tank, candidates: Array[Tank]) -> Tank:
	var nearest: Tank
	var best_distance := INF
	for candidate in candidates:
		if not is_instance_valid(candidate) or candidate.dead or candidate.is_queued_for_deletion() or candidate == source:
			continue
		var distance := source.global_position.distance_to(candidate.global_position)
		# Stationary vehicles are harder to spot; moving tanks reveal themselves sooner.
		var concealment := 0.78 if candidate.velocity.length() < 1.0 else 1.0
		if distance > 82.0 * concealment or not _has_line_of_sight(source, candidate):
			continue
		var distance_squared := distance * distance
		if distance_squared < best_distance:
			best_distance = distance_squared
			nearest = candidate
	return nearest

func _input(event: InputEvent) -> void:
	if paused or game_over:
		return
	var size := get_viewport().get_visible_rect().size
	if event is InputEventScreenDrag and event.position.x > size.x * 0.55 and event.position.y < size.y - 150.0:
		aim_yaw_offset = wrapf(aim_yaw_offset - event.relative.x * 0.0065, -PI, PI)
		aim_pitch_offset = clampf(aim_pitch_offset - event.relative.y * 0.0042, deg_to_rad(-12.0), deg_to_rad(20.0))
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		aim_yaw_offset = wrapf(aim_yaw_offset - event.relative.x * 0.0045, -PI, PI)
		aim_pitch_offset = clampf(aim_pitch_offset - event.relative.y * 0.0035, deg_to_rad(-12.0), deg_to_rad(20.0))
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
	arena_root = Node3D.new()
	arena_root.name = "BattleArena"
	add_child(arena_root)
	arena_root.add_child(floor_body)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(156, 156)
	ground.mesh = plane
	ground.position.y = -0.04
	var ground_colors := ["#77745c", "#77705c", "#aeb9bd"]
	ground.material_override = _terrain_material(selected_map)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena_root.add_child(ground)

	# Each battlefield has its own terrain profile, cover layout and visual palette.
	if selected_map == 0:
		_add_terrain_hill(Vector3(-55, -0.18, -8), 12.0, 3.0)
		_add_terrain_hill(Vector3(55, -0.18, 8), 12.0, 3.6)
		_add_terrain_hill(Vector3(0, -0.18, -58), 8.0, 2.4)
		_add_terrain_hill(Vector3(0, -0.18, 58), 8.0, 1.8)
	elif selected_map == 1:
		_add_terrain_hill(Vector3(-55, -0.18, -18), 14.0, 2.0)
		_add_terrain_hill(Vector3(55, -0.18, 18), 14.0, 2.3)
		_add_terrain_hill(Vector3(-55, -0.18, 48), 10.0, 1.4)
		_add_terrain_hill(Vector3(55, -0.18, -48), 10.0, 1.4)
	else:
		_add_terrain_hill(Vector3(-55, -0.18, -12), 16.0, 5.4)
		_add_terrain_hill(Vector3(55, -0.18, 12), 16.0, 6.0)
		_add_terrain_hill(Vector3(-55, -0.18, 48), 12.0, 3.5)
		_add_terrain_hill(Vector3(55, -0.18, -48), 12.0, 3.0)

	var road_color: String = ["#55584f", "#655c48", "#77858a"][selected_map]
	_add_flat(Vector3(0, -0.005, 0), Vector3(13, 0.05, 150), road_color)
	_add_flat(Vector3(-31, -0.005, 0), Vector3(5.5, 0.05, 150), "#696754" if selected_map != 2 else "#879397")
	_add_flat(Vector3(32, -0.005, 0), Vector3(5.5, 0.05, 150), "#696754" if selected_map != 2 else "#879397")
	for z in range(-65, 66, 14):
		_add_flat(Vector3(0, 0.04, float(z)), Vector3(0.28, 0.035, 5.2), "#b39b6d" if selected_map != 2 else "#d5e0e1")

	if selected_map == 0:
		# Abandoned steelworks: long sightlines broken by factory blocks and cargo.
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
	elif selected_map == 1:
		# Eastern village: staggered houses, courtyards, fences and barn cover.
		_add_building(Vector3(-55, 1.7, -15), Vector3(10, 3.5, 9), "#8a765c")
		_add_building(Vector3(55, 1.8, -15), Vector3(11, 3.7, 10), "#81745e")
		_add_building(Vector3(-55, 1.7, 15), Vector3(10, 3.5, 9), "#8c8069")
		_add_building(Vector3(55, 1.9, 15), Vector3(12, 3.9, 10), "#796d59")
		for z in [-22.0, 22.0]:
			_add_cover(Vector3(-19, 0.55, z), Vector3(12, 1.1, 0.35), "#75624b")
			_add_cover(Vector3(20, 0.55, z), Vector3(12, 1.1, 0.35), "#75624b")
		_add_cover(Vector3(0, 0.6, -33), Vector3(15, 1.2, 1.0), "#76654e")
		_add_cover(Vector3(0, 0.6, 34), Vector3(15, 1.2, 1.0), "#76654e")
		_add_cover(Vector3(-50, 0.7, 0), Vector3(2.0, 1.4, 12), "#75624b")
		_add_cover(Vector3(50, 0.7, 0), Vector3(2.0, 1.4, 12), "#75624b")
	else:
		# Frozen pass: narrow rock corridors, reinforced bunkers and ice barriers.
		_add_building(Vector3(-60, 2.0, -25), Vector3(14, 4.2, 10), "#89979b")
		_add_building(Vector3(60, 2.1, -25), Vector3(13, 4.4, 11), "#87959b")
		_add_building(Vector3(-60, 2.0, 25), Vector3(13, 4.0, 10), "#7f8e94")
		_add_building(Vector3(60, 2.1, 25), Vector3(14, 4.2, 10), "#8c999d")
		_add_cover(Vector3(-10, 1.0, -39), Vector3(12, 2.0, 2), "#9caaad")
		_add_cover(Vector3(12, 1.0, -12), Vector3(10, 2.0, 2), "#aab6b8")
		_add_cover(Vector3(-12, 1.0, 16), Vector3(10, 2.0, 2), "#9caaad")
		_add_cover(Vector3(14, 1.0, 43), Vector3(12, 2.0, 2), "#aab6b8")
		_add_cover(Vector3(-54, 1.1, 0), Vector3(2, 2.2, 14), "#93a2a7")
		_add_cover(Vector3(54, 1.1, 0), Vector3(2, 2.2, 14), "#93a2a7")
		_add_container(Vector3(-49, 1.3, -36), Color("#6e7e83"))
		_add_container(Vector3(49, 1.3, 36), Color("#65747a"))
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
		rock.material_override = _mat("#716f5d" if selected_map != 2 else "#c5d0d2", 1.0)
		arena_root.add_child(rock)
		var rock_body := StaticBody3D.new()
		rock_body.position = rock.position
		rock_body.scale = rock.scale
		var rock_collision := CollisionShape3D.new()
		var rock_shape := SphereShape3D.new()
		rock_shape.radius = sphere.radius * 0.78
		rock_collision.shape = rock_shape
		rock_body.add_child(rock_collision)
		arena_root.add_child(rock_body)
	for pos in [Vector3(-61, 0, -58), Vector3(61, 0, -58), Vector3(-61, 0, 58), Vector3(61, 0, 58)]:
		_add_watchtower(pos)
	_add_cover(Vector3(0, 0.9, -73), Vector3(145, 1.8, 2), "#595f56")
	_add_cover(Vector3(0, 0.9, 73), Vector3(145, 1.8, 2), "#595f56")
	_add_cover(Vector3(-73, 0.9, 0), Vector3(2, 1.8, 145), "#595f56")
	_add_cover(Vector3(73, 0.9, 0), Vector3(2, 1.8, 145), "#595f56")
	_populate_map_assets()
	_make_capture_points()

func _populate_map_assets() -> void:
	if selected_map == 0:
		_spawn_map_asset("res://assets/world/factory/crane.glb", Vector3(-46, 0, -8), 0.9, 0.0, Vector3(2.2, 8.0, 2.2))
		_spawn_map_asset("res://assets/world/factory/machine-fortified.glb", Vector3(43, 0, -17), 1.8, PI * 0.5, Vector3(3.0, 3.2, 3.0))
		_spawn_map_asset("res://assets/world/factory/pipe-large-long.glb", Vector3(-16, 1.2, 24), 1.35, PI * 0.5)
		_spawn_map_asset("res://assets/world/factory/pipe-large-bend.glb", Vector3(18, 1.1, -24), 1.3, 0.0)
		_spawn_map_asset("res://assets/world/factory/conveyor-bars.glb", Vector3(16, 0.1, 45), 1.2, PI * 0.5)
		_spawn_map_asset("res://assets/world/factory/box-large.glb", Vector3(45, 0.1, 48), 1.8, 0.0, Vector3(1.6, 1.5, 1.6))
	elif selected_map == 1:
		for pos in [Vector3(-62, 0, -55), Vector3(62, 0, -55), Vector3(-62, 0, 55), Vector3(62, 0, 55), Vector3(-64, 0, 0), Vector3(64, 0, 0)]:
			_spawn_map_asset("res://assets/world/nature/tree_oak.glb", pos, 1.55, randf() * TAU, Vector3(0.55, 6.0, 0.55))
		_spawn_map_asset("res://assets/world/nature/tree_detailed.glb", Vector3(-48, 0, 57), 1.4, 0.3, Vector3(0.45, 5.5, 0.45))
		_spawn_map_asset("res://assets/world/nature/tree_detailed.glb", Vector3(48, 0, -57), 1.4, 1.7, Vector3(0.45, 5.5, 0.45))
		_spawn_map_asset("res://assets/world/nature/fence_planks.glb", Vector3(-17, 0, 18), 1.5, PI * 0.5)
		_spawn_map_asset("res://assets/world/nature/fence_planks.glb", Vector3(17, 0, -18), 1.5, PI * 0.5)
		_spawn_map_asset("res://assets/world/nature/plant_bushDetailed.glb", Vector3(-44, 0, 50), 1.8)
		_spawn_map_asset("res://assets/world/nature/plant_bushDetailed.glb", Vector3(44, 0, -50), 1.8)
	else:
		for item in [["rock_largeA.glb", Vector3(-43, 0, -44), 1.7], ["rock_largeB.glb", Vector3(43, 0, -44), 1.8], ["rock_tallA.glb", Vector3(-44, 0, 43), 1.45], ["rock_largeA.glb", Vector3(44, 0, 43), 1.6], ["rock_largeB.glb", Vector3(-62, 0, 8), 1.8], ["rock_tallA.glb", Vector3(62, 0, -8), 1.5]]:
			_spawn_map_asset("res://assets/world/nature/" + str(item[0]), item[1], float(item[2]), randf() * TAU, Vector3(1.3, 1.6, 1.3))
		_spawn_map_asset("res://assets/world/nature/tree_pineTallA_detailed.glb", Vector3(-64, 0, -56), 1.35, 0.0, Vector3(0.5, 5.5, 0.5))
		_spawn_map_asset("res://assets/world/nature/tree_pineTallB_detailed.glb", Vector3(64, 0, 56), 1.35, 1.1, Vector3(0.5, 5.5, 0.5))

func _spawn_map_asset(path: String, at: Vector3, scale_value: float, yaw: float = 0.0, collision_size: Vector3 = Vector3.ZERO) -> void:
	if not ResourceLoader.exists(path):
		return
	var packed := load(path) as PackedScene
	if packed == null:
		return
	var prop := packed.instantiate() as Node3D
	if prop == null:
		return
	prop.position = at
	prop.rotation.y = yaw
	prop.scale = Vector3.ONE * scale_value
	arena_root.add_child(prop)
	if collision_size.length() > 0.01:
		var obstacle := StaticBody3D.new()
		obstacle.position = at + Vector3(0, collision_size.y * 0.5, 0)
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = collision_size
		shape_node.shape = shape
		obstacle.add_child(shape_node)
		arena_root.add_child(obstacle)

func _add_terrain_hill(center: Vector3, radius: float, height: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 7
	var segments := 32
	for ring in range(rings):
		var r0 := float(ring) / float(rings)
		var r1 := float(ring + 1) / float(rings)
		for segment in range(segments):
			var a0 := TAU * float(segment) / float(segments)
			var a1 := TAU * float(segment + 1) / float(segments)
			var p00 := _hill_vertex(r0, a0, radius, height)
			var p01 := _hill_vertex(r0, a1, radius, height)
			var p10 := _hill_vertex(r1, a0, radius, height)
			var p11 := _hill_vertex(r1, a1, radius, height)
			surface.add_vertex(p00)
			surface.add_vertex(p10)
			surface.add_vertex(p11)
			surface.add_vertex(p00)
			surface.add_vertex(p11)
			surface.add_vertex(p01)
	surface.generate_normals()
	var hill_mesh := surface.commit()
	var material := _terrain_material(selected_map)

	var hill := MeshInstance3D.new()
	hill.mesh = hill_mesh
	hill.position = center
	hill.material_override = material
	arena_root.add_child(hill)
	var body := StaticBody3D.new()
	body.position = center
	var collision := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(hill_mesh.get_faces())
	collision.shape = shape
	body.add_child(collision)
	arena_root.add_child(body)

func _hill_vertex(radial: float, angle: float, radius: float, height: float) -> Vector3:
	var y := height * pow(1.0 - radial, 1.65)
	return Vector3(cos(angle) * radius * radial, y, sin(angle) * radius * radial)

func _make_capture_points() -> void:
	capture_points.clear()
	var definitions := [
		{"id": "A", "position": Vector3(-39, 0.12, -29)},
		{"id": "B", "position": Vector3(0, 0.12, 0)},
		{"id": "C", "position": Vector3(39, 0.12, 29)}
	]
	var neutral := Color("#d6bd82")
	for definition in definitions:
		var point_id := str(definition["id"])
		var point_position: Vector3 = definition["position"]
		var material := StandardMaterial3D.new()
		material.albedo_color = neutral
		material.emission_enabled = true
		material.emission = neutral
		material.emission_energy_multiplier = 0.48
		material.roughness = 0.42

		var ring_node := MeshInstance3D.new()
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 4.5
		ring_mesh.outer_radius = 4.95
		ring_node.mesh = ring_mesh
		ring_node.position = point_position
		ring_node.material_override = material
		arena_root.add_child(ring_node)

		var beacon := MeshInstance3D.new()
		var beacon_mesh := CylinderMesh.new()
		beacon_mesh.top_radius = 0.075
		beacon_mesh.bottom_radius = 0.13
		beacon_mesh.height = 4.1
		beacon.mesh = beacon_mesh
		beacon.position = point_position + Vector3(0, 2.05, 0)
		beacon.material_override = material
		arena_root.add_child(beacon)

		var flag := Label3D.new()
		flag.text = point_id
		flag.position = point_position + Vector3(0, 5.3, 0)
		flag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		flag.font_size = 82
		flag.pixel_size = 0.012
		flag.outline_size = 10
		flag.modulate = neutral
		arena_root.add_child(flag)

		var caption := Label3D.new()
		caption.text = "НЕЙТРАЛЬНО"
		caption.position = point_position + Vector3(0, 3.9, 0)
		caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		caption.font_size = 23
		caption.pixel_size = 0.009
		caption.outline_size = 8
		caption.modulate = neutral
		arena_root.add_child(caption)

		capture_points.append({
			"id": point_id,
			"position": point_position,
			"progress": 0.5,
			"owner": -1,
			"ring": ring_node,
			"material": material,
			"flag": flag,
			"caption": caption
		})

func _reset_capture_points() -> void:
	capture_scores[0] = 0
	capture_scores[1] = 0
	capture_tick = 0.0
	objective_finish = false
	for index in range(capture_points.size()):
		var point := capture_points[index]
		point["progress"] = 0.5
		point["owner"] = -1
		var neutral := Color("#d6bd82")
		var material := point["material"] as StandardMaterial3D
		material.albedo_color = neutral
		material.emission = neutral
		var flag := point["flag"] as Label3D
		flag.modulate = neutral
		var caption := point["caption"] as Label3D
		caption.text = "НЕЙТРАЛЬНО"
		caption.modulate = neutral
		capture_points[index] = point
	if is_instance_valid(capture_score_label):
		capture_score_label.text = "ОЧКИ  СИНИЕ 000   •   000 КРАСНЫЕ"

func _update_capture_points(delta: float) -> void:
	if capture_points.is_empty():
		return
	var units := get_tree().get_nodes_in_group("tanks")
	var owned_counts := [0, 0]
	for index in range(capture_points.size()):
		var point := capture_points[index]
		var point_position: Vector3 = point["position"]
		var blue_count := 0
		var red_count := 0
		for unit in units:
			if not is_instance_valid(unit) or not (unit is Tank) or unit.dead:
				continue
			var offset: Vector3 = unit.global_position - point_position
			offset.y = 0.0
			if offset.length() <= 10.5:
				if unit.team == 0:
					blue_count += 1
				else:
					red_count += 1

		var contested := blue_count > 0 and red_count > 0
		var progress: float = point["progress"]
		if not contested:
			if blue_count > 0:
				progress = minf(1.0, progress + delta * 0.16)
			elif red_count > 0:
				progress = maxf(0.0, progress - delta * 0.16)
		var owner := -1
		if progress >= 0.999:
			owner = 0
			owned_counts[0] += 1
		elif progress <= 0.001:
			owner = 1
			owned_counts[1] += 1

		var zone_color := Color("#d6bd82")
		if contested:
			zone_color = Color("#f0c46a")
		elif owner == 0:
			zone_color = Color("#69c8e8")
		elif owner == 1:
			zone_color = Color("#df8067")
		var material := point["material"] as StandardMaterial3D
		material.albedo_color = zone_color
		material.emission = zone_color
		var flag := point["flag"] as Label3D
		flag.modulate = zone_color
		var caption := point["caption"] as Label3D
		var owner_text := "СПОРНО" if contested else ("СИНИЕ" if owner == 0 else ("КРАСНЫЕ" if owner == 1 else "ЗАХВАТ" ))
		caption.text = "%s  •  %d%%  •  %s" % [str(point["id"]), int(round(progress * 100.0)), owner_text]
		caption.modulate = zone_color
		point["progress"] = progress
		point["owner"] = owner
		capture_points[index] = point

	capture_tick += delta
	if capture_tick >= 1.0:
		capture_tick -= 1.0
		capture_scores[0] += owned_counts[0]
		capture_scores[1] += owned_counts[1]
		if is_instance_valid(capture_score_label):
			capture_score_label.text = "ОЧКИ  СИНИЕ %03d   •   %03d КРАСНЫЕ" % [capture_scores[0], capture_scores[1]]
		if capture_scores[0] >= 180 or capture_scores[1] >= 180:
			objective_finish = true
			_finish_battle(capture_scores[0] > capture_scores[1])

func _capture_position_for_team(team_id: int, index: int) -> Vector3:
	if capture_points.is_empty():
		return Vector3.ZERO
	var blue_route := [2, 1, 2, 1, 0, 1]
	var red_route := [0, 1, 0, 1, 2, 1, 0]
	var route: Array = blue_route if team_id == 0 else red_route
	var point_index := int(route[index % route.size()])
	var result: Vector3 = capture_points[point_index]["position"]
	return result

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
	arena_root.add_child(instance)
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
	arena_root.add_child(body)

func _mat(color: Variant, roughness: float = 0.82) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color if color is Color else Color(String(color))
	material.roughness = roughness
	return material

func _terrain_material(map_index: int) -> ShaderMaterial:
	var shader_material := ShaderMaterial.new()
	shader_material.shader = load("res://assets/shaders/terrain_ground.gdshader") as Shader
	var palettes := [
		[Color("#77745f"), Color("#a49b7a"), Color("#4c4e43")],
		[Color("#76664f"), Color("#a28a69"), Color("#453f32")],
		[Color("#aebdc1"), Color("#e0e6e5"), Color("#65767d")]
	]
	var palette: Array = palettes[clampi(map_index, 0, 2)]
	shader_material.set_shader_parameter("base_tint", palette[0])
	shader_material.set_shader_parameter("light_tint", palette[1])
	shader_material.set_shader_parameter("dark_tint", palette[2])
	shader_material.set_shader_parameter("detail_scale", 1.0 if map_index != 2 else 0.72)
	var surface_id: String = TERRAIN_SURFACE_IDS[clampi(selected_surface, 0, TERRAIN_SURFACE_IDS.size() - 1)]
	var albedo_texture := _load_terrain_texture(surface_id, "diff")
	var normal_texture := _load_terrain_texture(surface_id, "nor_gl")
	var roughness_texture := _load_terrain_texture(surface_id, "rough")
	var ao_texture := _load_terrain_texture(surface_id, "ao")
	if albedo_texture != null and normal_texture != null and roughness_texture != null and ao_texture != null:
		shader_material.set_shader_parameter("ground_albedo", albedo_texture)
		shader_material.set_shader_parameter("ground_normal", normal_texture)
		shader_material.set_shader_parameter("ground_roughness", roughness_texture)
		shader_material.set_shader_parameter("ground_ao", ao_texture)
		shader_material.set_shader_parameter("use_pbr_textures", true)
		print("PBR_TERRAIN_ACTIVE: ", surface_id)
	return shader_material

func _load_terrain_texture(surface_id: String, map_name: String) -> Texture2D:
	var cache_key := surface_id + "_" + map_name
	if terrain_texture_cache.has(cache_key):
		return terrain_texture_cache[cache_key] as Texture2D
	const ARCHIVE_PATH := "res://assets/terrain_pbr_library.zip"
	if not FileAccess.file_exists(ARCHIVE_PATH):
		return null
	var reader := ZIPReader.new()
	if reader.open(ARCHIVE_PATH) != OK:
		return null
	var entry := "assets/terrain_pbr/%s/2k/%s_%s_2k.jpg" % [surface_id, surface_id, map_name]
	var image_bytes := reader.read_file(entry)
	reader.close()
	if image_bytes.is_empty():
		return null
	var image := Image.new()
	if image.load_jpg_from_buffer(image_bytes) != OK:
		return null
	var texture := ImageTexture.create_from_image(image)
	terrain_texture_cache[cache_key] = texture
	return texture

func _spawn_player() -> void:
	var stats := _selected_tank_stats()
	player = TankScript.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.player_controlled = true
	player.team = 0
	player.tank_name = str(stats["name"])
	player.tank_style = selected_tank
	player.hp = int(stats["hp"])
	player.max_hp = int(stats["hp"])
	player.move_speed = float(stats["speed"])
	player.reload_time = float(stats["reload"])
	player.shot_damage = int(stats["damage"])
	player.armor_multiplier = float(stats["armor"])
	player.position = Vector3.ZERO if in_garage else Vector3(0, 0, 45)
	player.destroyed.connect(_on_player_destroyed)
	add_child(player)

func _start_wave() -> void:
	allies.clear()
	enemies.clear()
	player_destroyed = false
	battle_time = 0.0
	_reset_capture_points()
	var ally_positions := [
		Vector3(-25, 0, 56), Vector3(-17, 0, 62), Vector3(-8, 0, 59),
		Vector3(8, 0, 59), Vector3(17, 0, 62), Vector3(25, 0, 56)
	]
	for i in range(6):
		_spawn_ally(i, ally_positions[i])
	var enemy_positions := [
		Vector3(-43, 0, -45), Vector3(-27, 0, -54), Vector3(-9, 0, -58),
		Vector3(9, 0, -58), Vector3(27, 0, -54), Vector3(43, 0, -45),
		Vector3(0, 0, -31)
	]
	for i in range(7):
		_spawn_enemy(i, enemy_positions[i])

func _spawn_ally(index: int, pos: Vector3) -> void:
	var ally: Tank = TankScript.new()
	ally.process_mode = Node.PROCESS_MODE_PAUSABLE
	ally.team = 0
	ally.tank_name = ["T-34-85", "ИС-2", "КВ-2"][index % 3]
	ally.tank_style = index % 3
	ally.position = pos
	ally.hp = [520, 920, 640][index % 3]
	ally.max_hp = ally.hp
	ally.armor_multiplier = [0.94, 1.22, 1.05][ally.tank_style]
	ally.move_speed = [10.0, 7.4, 8.8][index % 3]
	ally.has_capture_goal = true
	ally.capture_goal = _capture_position_for_team(0, index)
	ally.reload_time = [4.8, 8.4, 12.0][index % 3]
	ally.shot_damage = [180, 390, 560][index % 3]
	ally.destroyed.connect(_on_ally_destroyed)
	add_child(ally)
	allies.append(ally)

func _spawn_enemy(index: int, pos: Vector3) -> void:
	if game_over:
		return
	var enemy: Tank = TankScript.new()
	enemy.process_mode = Node.PROCESS_MODE_PAUSABLE
	enemy.team = 1
	enemy.target = player
	enemy.position = pos
	enemy.has_capture_goal = true
	enemy.capture_goal = _capture_position_for_team(1, index)
	enemy.tank_style = index % 3
	enemy.tank_name = ["T-34-85", "ИС-2", "КВ-2"][index % 3]
	if enemy.tank_style == 0:
		enemy.hp = 390 + wave * 20
		enemy.move_speed = 10.4
		enemy.reload_time = 4.8
		enemy.shot_damage = 170
	elif enemy.tank_style == 1:
		enemy.hp = 680 + wave * 28
		enemy.move_speed = 7.0
		enemy.reload_time = 8.4
		enemy.shot_damage = 360
	else:
		enemy.hp = 480 + wave * 24
		enemy.move_speed = 8.6
		enemy.reload_time = 12.0
		enemy.shot_damage = 520
	enemy.max_hp = enemy.hp
	enemy.armor_multiplier = [0.92, 1.28, 1.08][enemy.tank_style]
	enemy.destroyed.connect(_on_enemy_destroyed)
	add_child(enemy)
	enemies.append(enemy)

func _on_enemy_destroyed(tank: Tank) -> void:
	enemies.erase(tank)
	kills += 1
	credits += 120
	experience += 50
	if kills >= 3 and not mission_claimed:
		mission_claimed = true
		credits += 600
		experience += 250
		print("MISSION COMPLETE: +600 credits, +250 XP")
	_save_profile()
	if enemies.is_empty() and not game_over:
		_finish_battle(true)

func _on_ally_destroyed(tank: Tank) -> void:
	allies.erase(tank)
	if not is_instance_valid(player) and allies.is_empty() and not game_over:
		_finish_battle(false)

func _finish_battle(victory: bool) -> void:
	if game_over:
		return
	game_over = true
	fire_held = false
	move_vector = Vector2.ZERO
	if victory:
		credits += 1200
		experience += 500
		if objective_finish:
			_show_overlay("ПОБЕДА  •  ТОЧКИ ЗАХВАЧЕНЫ", "Контроль карты выигран  •  %d уничтожено  •  +1200 кредитов" % kills, "В ГАРАЖ")
		else:
			_show_overlay("ПОБЕДА  •  КОМАНДА ПРОТИВНИКА УНИЧТОЖЕНА", "Бой 7 на 7 завершён  •  %d уничтожено  •  +1200 кредитов" % kills, "В АНГАР")
	else:
		if objective_finish:
			_show_overlay("ПОРАЖЕНИЕ  •  ТОЧКИ ПОТЕРЯНЫ", "Противник набрал преимущество  •  %d уничтожено" % kills, "В ГАРАЖ")
		else:
			_show_overlay("ПОРАЖЕНИЕ  •  КОМАНДА УНИЧТОЖЕНА", "Бой завершён  •  %d уничтожено  •  врагов осталось: %d" % [kills, enemies.size()], "В АНГАР")
	_save_profile()
	get_tree().paused = true

func _on_player_destroyed(_tank: Tank) -> void:
	player_destroyed = true
	fire_held = false
	move_vector = Vector2.ZERO
	if allies.is_empty():
		_finish_battle(false)
	else:
		target_label.text = "ТАНК УНИЧТОЖЕН  •  НАБЛЮДЕНИЕ ЗА СОЮЗНИКАМИ"


func _load_profile() -> void:
	var config := ConfigFile.new()
	if config.load("user://tank_frontier.cfg") != OK:
		return
	credits = int(config.get_value("profile", "credits", credits))
	experience = int(config.get_value("profile", "experience", experience))
	selected_tank = clampi(int(config.get_value("profile", "selected_tank", 0)), 0, 2)
	selected_map = clampi(int(config.get_value("profile", "selected_map", 0)), 0, 2)
	selected_surface = clampi(int(config.get_value("profile", "selected_surface", 0)), 0, TERRAIN_SURFACE_IDS.size() - 1)
	engine_level = clampi(int(config.get_value("upgrades", "engine", 0)), 0, 5)
	armor_level = clampi(int(config.get_value("upgrades", "armor", 0)), 0, 5)
	gun_level = clampi(int(config.get_value("upgrades", "gun", 0)), 0, 5)
	mission_claimed = bool(config.get_value("profile", "mission_claimed", false))
	var saved_unlocks: Array = config.get_value("profile", "unlocked_tanks", [true, false, false])
	for index in range(3):
		unlocked_tanks[index] = bool(saved_unlocks[index]) if index < saved_unlocks.size() else index == 0

func _save_profile() -> void:
	var config := ConfigFile.new()
	config.set_value("profile", "credits", credits)
	config.set_value("profile", "experience", experience)
	config.set_value("profile", "selected_tank", selected_tank)
	config.set_value("profile", "selected_map", selected_map)
	config.set_value("profile", "selected_surface", selected_surface)
	config.set_value("profile", "mission_claimed", mission_claimed)
	config.set_value("profile", "unlocked_tanks", unlocked_tanks)
	config.set_value("upgrades", "engine", engine_level)
	config.set_value("upgrades", "armor", armor_level)
	config.set_value("upgrades", "gun", gun_level)
	config.save("user://tank_frontier.cfg")

func _selected_tank_stats() -> Dictionary:
	var stats := {}
	match selected_tank:
		0:
			stats = {"name": "T-34-85", "hp": 1100, "speed": 12.5, "reload": 4.8, "damage": 180, "role": "СРЕДНИЙ ТАНК  •  МОБИЛЬНАЯ ПОДДЕРЖКА"}
		1:
			stats = {"name": "ИС-2", "hp": 1700, "speed": 8.8, "reload": 8.4, "damage": 390, "role": "ТЯЖЁЛЫЙ ТАНК  •  БРОНЯ И ПРОРЫВ"}
		2:
			stats = {"name": "КВ-2", "hp": 1500, "speed": 7.8, "reload": 12.0, "damage": 560, "role": "ТЯЖЁЛЫЙ ШТУРМОВОЙ  •  МОЩНОЕ ОРУДИЕ"}
	stats["hp"] = int(stats["hp"]) + armor_level * 160
	stats["speed"] = float(stats["speed"]) + engine_level * 0.45
	stats["damage"] = int(stats["damage"]) + gun_level * 32
	stats["armor"] = [0.95, 1.38, 1.24][selected_tank] * (1.0 + armor_level * 0.1)
	stats["reload"] = maxf(0.55, float(stats["reload"]) - gun_level * 0.055)
	return stats

func _make_garage_environment() -> void:
	garage_root = Node3D.new()
	garage_root.name = "CommandGarage"
	add_child(garage_root)
	var floor := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(82, 82)
	floor.mesh = floor_mesh
	floor.position.y = -0.24
	floor.material_override = _mat("#353c3b", 0.92)
	garage_root.add_child(floor)
	var platform := MeshInstance3D.new()
	var platform_mesh := CylinderMesh.new()
	platform_mesh.top_radius = 10.4
	platform_mesh.bottom_radius = 10.4
	platform_mesh.height = 0.34
	platform_mesh.radial_segments = 96
	platform.mesh = platform_mesh
	platform.position.y = -0.17
	platform.material_override = _mat("#515956", 0.7)
	garage_root.add_child(platform)
	var platform_trim := MeshInstance3D.new()
	var trim_mesh := CylinderMesh.new()
	trim_mesh.top_radius = 10.65
	trim_mesh.bottom_radius = 10.65
	trim_mesh.height = 0.08
	trim_mesh.radial_segments = 96
	platform_trim.mesh = trim_mesh
	platform_trim.position.y = 0.02
	platform_trim.material_override = _mat("#bd9150", 0.48)
	garage_root.add_child(platform_trim)
	# A large hangar gives the garage a distinct 3D space instead of the combat map.
	_garage_box(Vector3(0, 7.5, 23), Vector3(58, 15, 1.4), "#202a2d")
	_garage_box(Vector3(-28, 7.5, 0), Vector3(1.4, 15, 48), "#293438")
	_garage_box(Vector3(28, 7.5, 0), Vector3(1.4, 15, 48), "#293438")
	_garage_box(Vector3(0, 14.8, 0), Vector3(58, 0.8, 48), "#1c2629")
	for x in [-22.0, -11.0, 11.0, 22.0]:
		_garage_box(Vector3(x, 7.0, -18.0), Vector3(0.72, 14, 0.9), "#59615d")
		_garage_box(Vector3(x, 13.4, -17.5), Vector3(3.2, 0.24, 0.3), "#bd8e48")
	for x in [-16.0, 0.0, 16.0]:
		var window := MeshInstance3D.new()
		var pane := BoxMesh.new()
		pane.size = Vector3(7.5, 5.0, 0.16)
		window.mesh = pane
		window.position = Vector3(x, 8.4, 22.15)
		window.material_override = _mat("#405b62", 0.24)
		garage_root.add_child(window)
	var key_light := OmniLight3D.new()
	key_light.position = Vector3(0, 11, 1)
	key_light.light_color = Color("#f6dfb2")
	key_light.light_energy = 4.2
	key_light.omni_range = 38.0
	garage_root.add_child(key_light)
	for x in [-18.0, 18.0]:
		var side_light := OmniLight3D.new()
		side_light.position = Vector3(x, 9.0, -5.0)
		side_light.light_color = Color("#d9e7ed")
		side_light.light_energy = 2.1
		side_light.omni_range = 24.0
		garage_root.add_child(side_light)

func _garage_box(pos: Vector3, size: Vector3, color: String) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = _mat(color, 0.86)
	garage_root.add_child(instance)

func _make_garage() -> void:
	garage_screen = ColorRect.new()
	garage_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	garage_screen.color = Color(0.012, 0.02, 0.023, 0.24)
	garage_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(garage_screen)

	# Clean command-centre layout: the 3D vehicle remains the hero of the screen.
	var top := _panel(garage_screen, Vector2(18, 14), Vector2(1244, 66), "#10191c", "#465a55")
	var brand := _label("TANK FRONTIER", 24, "#f2f0e7")
	brand.position = Vector2(22, 5)
	brand.size = Vector2(270, 30)
	top.add_child(brand)
	var edition := _label("БРОНЕВОЙ АНГАР  /  КОМАНДНЫЙ ЦЕНТР", 10, "#9eafa5")
	edition.position = Vector2(24, 37)
	edition.size = Vector2(340, 18)
	top.add_child(edition)
	garage_wallet = _label("", 15, "#e5c27b")
	garage_wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	garage_wallet.position = Vector2(700, 13)
	garage_wallet.size = Vector2(510, 38)
	top.add_child(garage_wallet)

	var nav := _panel(garage_screen, Vector2(18, 94), Vector2(164, 540), "#10191c", "#344944")
	var nav_title := _label("НАВИГАЦИЯ", 10, "#b5a477")
	nav_title.position = Vector2(18, 12)
	nav_title.size = Vector2(128, 24)
	nav.add_child(nav_title)
	var nav_items := ["АНГАР", "ЗАДАЧИ", "МАШИНЫ", "ИССЛЕДОВАНИЯ", "АРСЕНАЛ"]
	for i in range(nav_items.size()):
		var nav_button := _button(nav, nav_items[i], Vector2(10, 48 + i * 66), Vector2(144, 52), "#263b35" if i == 0 else "#1b292b")
		nav_button.add_theme_font_size_override("font_size", 12)
		nav_button.pressed.connect(_show_garage_section.bind(i))

	# Vehicle information and upgrades are grouped in one readable right rail.
	var info_panel := _panel(garage_screen, Vector2(930, 94), Vector2(332, 540), "#10191c", "#52635a")
	var eyebrow := _label("ВЫБРАННАЯ МАШИНА", 10, "#b5a477")
	eyebrow.position = Vector2(20, 12)
	eyebrow.size = Vector2(285, 22)
	info_panel.add_child(eyebrow)
	garage_info = _label("", 15, "#edf0e8")
	garage_info.position = Vector2(20, 42)
	garage_info.size = Vector2(292, 126)
	garage_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_panel.add_child(garage_info)
	var divider := ColorRect.new()
	divider.position = Vector2(20, 174)
	divider.size = Vector2(292, 1)
	divider.color = Color("#40524a")
	info_panel.add_child(divider)
	var upgrade_title := _label("УЛУЧШЕНИЯ  /  МАКС. УРОВЕНЬ 5", 10, "#b5a477")
	upgrade_title.position = Vector2(20, 184)
	upgrade_title.size = Vector2(292, 22)
	info_panel.add_child(upgrade_title)
	engine_upgrade_button = _button(info_panel, "", Vector2(18, 214), Vector2(296, 48), "#243a31")
	engine_upgrade_button.add_theme_font_size_override("font_size", 11)
	engine_upgrade_button.pressed.connect(func(): _buy_upgrade("engine"))
	armor_upgrade_button = _button(info_panel, "", Vector2(18, 270), Vector2(296, 48), "#3b3528")
	armor_upgrade_button.add_theme_font_size_override("font_size", 11)
	armor_upgrade_button.pressed.connect(func(): _buy_upgrade("armor"))
	gun_upgrade_button = _button(info_panel, "", Vector2(18, 326), Vector2(296, 48), "#29383b")
	gun_upgrade_button.add_theme_font_size_override("font_size", 11)
	gun_upgrade_button.pressed.connect(func(): _buy_upgrade("gun"))
	var battle := _button(info_panel, "ВСТУПИТЬ В БОЙ", Vector2(18, 397), Vector2(296, 72), "#c4a15e")
	battle.add_theme_font_size_override("font_size", 21)
	battle.add_theme_color_override("font_color", Color("#17201b"))
	battle.pressed.connect(_start_battle)
	var note := _label("7 × 7  •  ЗАХВАТ БАЗЫ  •  БОЙ С БОТАМИ", 9, "#91a198")
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.position = Vector2(18, 482)
	note.size = Vector2(296, 26)
	info_panel.add_child(note)

	# Battlefield selection sits above the vehicle carousel.
	var map_panel := _panel(garage_screen, Vector2(208, 505), Vector2(700, 54), "#10191c", "#52635a")
	var map_caption := _label("КАРТА", 9, "#b5a477")
	map_caption.position = Vector2(12, 4)
	map_caption.size = Vector2(72, 16)
	map_panel.add_child(map_caption)
	map_choice_buttons.clear()
	var map_names := ["ЗАВОД", "ПОСЁЛОК", "ПЕРЕВАЛ"]
	for i in range(3):
		var map_button := _button(map_panel, map_names[i], Vector2(92 + i * 198, 8), Vector2(184, 38), "#34483e" if i == selected_map else "#202d2d")
		map_button.add_theme_font_size_override("font_size", 11)
		map_button.pressed.connect(_select_map.bind(i))
		map_choice_buttons.append(map_button)

	# Vehicle carousel sits below the 3D preview, not on top of the tank.
	var selection := _panel(garage_screen, Vector2(208, 570), Vector2(700, 64), "#10191c", "#52635a")
	var choose_title := _label("КОЛЛЕКЦИЯ ТЕХНИКИ", 9, "#b5a477")
	choose_title.position = Vector2(12, 1)
	choose_title.size = Vector2(210, 18)
	selection.add_child(choose_title)
	tank_choice_buttons.clear()
	var vehicle_names := ["T-34-85  /  VI", "ИС-2  /  VII", "КВ-2  /  VI"]
	var vehicle_colors := ["#344b3b", "#594832", "#35464b"]
	for i in range(3):
		var choice := _button(selection, vehicle_names[i], Vector2(12 + i * 228, 22), Vector2(216, 36), vehicle_colors[i])
		choice.add_theme_font_size_override("font_size", 12)
		choice.pressed.connect(_select_tank.bind(i))
		tank_choice_buttons.append(choice)
	_refresh_garage()
	_refresh_map_buttons()

func _show_garage_section(section: int) -> void:
	if is_instance_valid(garage_section_overlay):
		garage_section_overlay.queue_free()
		garage_section_overlay = null
	if section == 0:
		return
	garage_section_overlay = ColorRect.new()
	garage_section_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	garage_section_overlay.color = Color(0.008, 0.015, 0.018, 0.86)
	garage_section_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	garage_screen.add_child(garage_section_overlay)
	var panel := _panel(garage_section_overlay, Vector2(260, 100), Vector2(760, 520), "#182326", "#9a987d")
	var titles := ["ГАРАЖ", "БОЕВЫЕ ЗАДАЧИ", "АНГАР ТЕХНИКИ", "ИССЛЕДОВАНИЕ ТАНКОВ", "АРСЕНАЛ"]
	var title := _label(titles[clampi(section, 0, 4)], 24, "#f1ead8")
	title.position = Vector2(28, 22)
	title.size = Vector2(680, 42)
	panel.add_child(title)
	var close := _button(panel, "✕", Vector2(690, 18), Vector2(44, 42), "#3c4842")
	close.pressed.connect(func():
		garage_section_overlay.queue_free()
		garage_section_overlay = null
	)
	match section:
		1:
			var mission_status := ""
			if mission_claimed:
				mission_status = "ВЫПОЛНЕНО  •  НАГРАДА ПОЛУЧЕНА"
			else:
				mission_status = "ПРОГРЕСС ТЕКУЩЕГО БОЯ: %d / 3" % mini(kills, 3)
			var mission := _label("БОЕВОЕ ЗАДАНИЕ\nУничтожь 3 вражеских танка за один бой.\nНаграда: 600 кредитов и 250 опыта.\n\n%s\n\nПобеда в режиме 7 на 7 приносит дополнительные награды." % mission_status, 17, "#d5dfd1")
			mission.position = Vector2(38, 104)
			mission.size = Vector2(670, 190)
			mission.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			panel.add_child(mission)
			var start := _button(panel, "НАЧАТЬ БОЙ", Vector2(38, 340), Vector2(300, 64), "#b9df59")
			start.add_theme_color_override("font_color", Color("#20291c"))
			start.pressed.connect(func():
				garage_section_overlay.queue_free()
				garage_section_overlay = null
				_start_battle()
			)
		2:
			var list := _label("КОЛЛЕКЦИЯ МАШИН\n\nT-34-85  •  СРЕДНИЙ ТАНК\nМанёвренность, быстрый перезаряд и поддержка флангов.\n\nИС-2  •  ТЯЖЁЛЫЙ ТАНК\nКрепкая лобовая броня и высокий разовый урон.\n\nКВ-2  •  ШТУРМОВОЙ ТАНК\nМощный фугасный снаряд, медленная перезарядка.", 15, "#d5dfd1")
			list.position = Vector2(38, 90)
			list.size = Vector2(670, 230)
			list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			panel.add_child(list)
			for i in range(3):
				var names := ["T-34-85  •  ВЫБРАТЬ", "ИС-2  •  ВЫБРАТЬ", "КВ-2  •  ВЫБРАТЬ"]
				var pick := _button(panel, names[i], Vector2(38 + i * 225, 360), Vector2(210, 62), ["#455b47", "#6e5940", "#4b5c62"][i])
				pick.add_theme_font_size_override("font_size", 12)
				pick.pressed.connect(_select_tank_from_overlay.bind(i))
		3:
			var tree := _label("ИССЛЕДОВАНИЕ СОВЕТСКОЙ ВЕТКИ\n\nТекущий запас: %d XP\n\nОткрывайте машины за боевой опыт. Каждая следующая машина даёт новую роль, броню и баллистику." % experience, 16, "#d5dfd1")
			tree.position = Vector2(38, 88)
			tree.size = Vector2(670, 105)
			panel.add_child(tree)
			var t34 := _button(panel, "T-34-85  •  ОТКРЫТ", Vector2(38, 220), Vector2(205, 72), "#455b47")
			t34.disabled = true
			var is2_text := "ИС-2  •  ОТКРЫТ" if unlocked_tanks[1] else "ИС-2  •  1 200 XP"
			var is2 := _button(panel, is2_text, Vector2(267, 220), Vector2(205, 72), "#6e5940")
			is2.disabled = unlocked_tanks[1]
			is2.pressed.connect(_unlock_tank.bind(1))
			var kv2_text := "КВ-2  •  ОТКРЫТ" if unlocked_tanks[2] else "КВ-2  •  2 800 XP"
			var kv2 := _button(panel, kv2_text, Vector2(496, 220), Vector2(205, 72), "#4b5c62")
			kv2.disabled = unlocked_tanks[2]
			kv2.pressed.connect(_unlock_tank.bind(2))
			var progress := _label("T-34-85  ─────────▶  ИС-2  ─────────▶  КВ-2\n\nОткрытие техники постоянно сохраняется в профиле.", 13, "#aab9ae")
			progress.position = Vector2(38, 324)
			progress.size = Vector2(660, 70)
			panel.add_child(progress)
		4:
			var ammo := _label("БОЕПРИПАСЫ\nББ — универсальный снаряд с нормализацией брони.\nБП — высокая скорость и пробитие, сниженный урон.\nОФ — взрывной урон по слабым зонам и открытым модулям.", 12, "#d5dfd1")
			ammo.position = Vector2(38, 76)
			ammo.size = Vector2(670, 86)
			ammo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			panel.add_child(ammo)
			var surface_title := _label("БИБЛИОТЕКА ГРУНТОВ  •  2K PBR  •  ВЫБРАНО: %s" % TERRAIN_SURFACE_NAMES[selected_surface], 11, "#d6c18c")
			surface_title.position = Vector2(38, 172)
			surface_title.size = Vector2(670, 22)
			panel.add_child(surface_title)
			for surface_index in range(TERRAIN_SURFACE_NAMES.size()):
				var column := surface_index % 3
				var row_index := int(surface_index / 3)
				var surface_label: String = TERRAIN_SURFACE_NAMES[surface_index] + ("  ✓" if surface_index == selected_surface else "")
				var surface_button := _button(panel, surface_label, Vector2(38 + column * 224, 204 + row_index * 40), Vector2(210, 34), "#455b47" if surface_index == selected_surface else "#253437")
				surface_button.add_theme_font_size_override("font_size", 9)
				surface_button.pressed.connect(_select_surface.bind(surface_index))
	var footer := _label("TANK FRONTIER  •  COMMAND CENTER", 10, "#9aa99e")
	footer.position = Vector2(38, 472)
	footer.size = Vector2(400, 20)
	panel.add_child(footer)

func _select_map(kind: int) -> void:
	selected_map = clampi(kind, 0, 2)
	_save_profile()
	if is_instance_valid(arena_root):
		arena_root.visible = false
		arena_root.queue_free()
	_make_arena()
	arena_root.visible = false
	_refresh_map_buttons()

func _select_surface(kind: int) -> void:
	selected_surface = clampi(kind, 0, TERRAIN_SURFACE_IDS.size() - 1)
	terrain_texture_cache.clear()
	_save_profile()
	if is_instance_valid(arena_root):
		arena_root.visible = false
		arena_root.queue_free()
	_make_arena()
	arena_root.visible = false
	_show_garage_section(4)

func _refresh_map_buttons() -> void:
	var colors := ["#34483e", "#202d2d"]
	for i in range(map_choice_buttons.size()):
		if is_instance_valid(map_choice_buttons[i]):
			var style := StyleBoxFlat.new()
			style.bg_color = Color(colors[0] if i == selected_map else colors[1])
			style.border_color = Color("#c1d77d") if i == selected_map else Color("#40514b")
			style.set_border_width_all(1)
			style.set_corner_radius_all(10)
			map_choice_buttons[i].add_theme_stylebox_override("normal", style)

func _unlock_tank(kind: int) -> void:
	if kind < 1 or kind > 2 or unlocked_tanks[kind]:
		return
	var required_xp: int = [0, 1200, 2800][kind]
	if experience < required_xp:
		garage_info.text = "НЕДОСТАТОЧНО ОПЫТА  •  НУЖНО %d XP" % required_xp
		return
	unlocked_tanks[kind] = true
	_save_profile()
	_refresh_garage()
	_show_garage_section(3)

func _select_tank_from_overlay(kind: int) -> void:
	_select_tank(kind)
	if is_instance_valid(garage_section_overlay):
		garage_section_overlay.queue_free()
	garage_section_overlay = null

func _refresh_garage() -> void:
	if not is_instance_valid(garage_wallet):
		return
	garage_wallet.text = "КРЕДИТЫ  %s     •     ОПЫТ  %s" % [str(credits), str(experience)]
	var stats := _selected_tank_stats()
	garage_info.text = "%s\n%s\n\nПРОЧНОСТЬ     %d\nСКОРОСТЬ       %.1f\nУРОН              %d\nПЕРЕЗАРЯДКА  %.2f с" % [
		stats["name"], stats["role"], stats["hp"], stats["speed"], stats["damage"], stats["reload"]
	]
	engine_upgrade_button.text = "ДВИГАТЕЛЬ  ·  ур. %d  ·  %d CR" % [engine_level, 500 + engine_level * 350]
	armor_upgrade_button.text = "БРОНЯ  ·  ур. %d  ·  %d CR" % [armor_level, 500 + armor_level * 350]
	gun_upgrade_button.text = "ОРУДИЕ  ·  ур. %d  ·  %d CR" % [gun_level, 500 + gun_level * 350]
	engine_upgrade_button.disabled = engine_level >= 5
	armor_upgrade_button.disabled = armor_level >= 5
	gun_upgrade_button.disabled = gun_level >= 5
	for i in range(tank_choice_buttons.size()):
		var state := ""
		if i == selected_tank:
			state = "   ✓"
		elif not unlocked_tanks[i]:
			var research_cost: int = [0, 1200, 2800][i]
			state = "   ОТКРЫТЬ • %d XP" % research_cost
		tank_choice_buttons[i].text = ["T-34-85  /  VI", "ИС-2  /  VII", "КВ-2  /  VI"][i] + state
		tank_choice_buttons[i].disabled = not unlocked_tanks[i]

func _select_tank(kind: int) -> void:
	selected_tank = clampi(kind, 0, 2)
	if not unlocked_tanks[selected_tank]:
		return
	if is_instance_valid(player):
		player.queue_free()
		_spawn_player()
	_save_profile()
	_refresh_garage()

func _buy_upgrade(kind: String) -> void:
	var level := engine_level if kind == "engine" else (armor_level if kind == "armor" else gun_level)
	if level >= 5:
		return
	var cost := 500 + level * 350
	if credits < cost:
		garage_info.text = "НЕДОСТАТОЧНО КРЕДИТОВ  •  УНИЧТОЖАЙТЕ ТАНКИ ПРОТИВНИКА"
		return
	credits -= cost
	match kind:
		"engine":
			engine_level += 1
		"armor":
			armor_level += 1
		"gun":
			gun_level += 1
	_save_profile()
	_select_tank(selected_tank)
	_refresh_garage()

func _start_battle() -> void:
	if is_instance_valid(loading_overlay):
		loading_overlay.queue_free()
	loading_overlay = ColorRect.new()
	loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.color = Color("#0b1113")
	loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	loading_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	ui_root.add_child(loading_overlay)
	var title := _label("ПОДГОТОВКА К БОЮ", 30, "#f0e9d8")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(280, 220)
	title.size = Vector2(720, 54)
	loading_overlay.add_child(title)
	var subtitle := _label("ЗАГРУЗКА АРЕНЫ  •  ПРОВЕРКА ТЕХНИКИ  •  РАЗВЁРТЫВАНИЕ КОМАНД", 12, "#a9b5aa")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.position = Vector2(250, 286)
	subtitle.size = Vector2(780, 30)
	loading_overlay.add_child(subtitle)
	var bar := ColorRect.new()
	bar.position = Vector2(390, 350)
	bar.size = Vector2(500, 10)
	bar.color = Color("#293532")
	loading_overlay.add_child(bar)
	loading_progress_fill = ColorRect.new()
	loading_progress_fill.size = Vector2(0, 10)
	loading_progress_fill.color = Color("#c1d77d")
	bar.add_child(loading_progress_fill)
	loading_status = _label("ИНИЦИАЛИЗАЦИЯ БОЕВОЙ ЗОНЫ  •  0%", 11, "#d4c79f")
	loading_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_status.position = Vector2(350, 380)
	loading_status.size = Vector2(580, 24)
	loading_overlay.add_child(loading_status)
	garage_screen.visible = false
	overlay.visible = false
	paused = true
	get_tree().paused = true
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_method(_set_loading_progress, 0.0, 1.0, 1.65)
	tween.tween_callback(_enter_battle_after_loading)

func _set_loading_progress(value: float) -> void:
	if not is_instance_valid(loading_progress_fill):
		return
	loading_progress_fill.size.x = 500.0 * value
	var stages := ["ПРОВЕРКА ТЕХНИКИ", "ЗАГРУЗКА ЛАНДШАФТА", "РАССТАНОВКА КОМАНД", "АРЕНА ГОТОВА"]
	var stage_index := mini(3, int(value * 4.0))
	loading_status.text = "%s  •  %d%%" % [stages[stage_index], int(value * 100.0)]

func _enter_battle_after_loading() -> void:
	if is_instance_valid(loading_overlay):
		loading_overlay.queue_free()
	loading_overlay = null
	if is_instance_valid(player):
		player.hp = player.max_hp
		player.dead = false
	in_garage = false
	garage_root.visible = false
	arena_root.visible = true
	if is_instance_valid(player):
		player.global_position = Vector3(0, 0, 45)
		player.rotation = Vector3.ZERO
	aim_yaw_offset = 0.0
	aim_pitch_offset = 0.0
	paused = false
	game_over = false
	kills = 0
	wave = 1
	target_scan_timer = 0.0
	player_target_cache = null
	visible_contacts_cache.clear()
	repair_used = false
	if is_instance_valid(repair_button):
		repair_button.disabled = false
		repair_button.text = "РЕМКОМПЛЕКТ  +25%"
	get_tree().paused = false
	_start_wave()

func _return_to_garage() -> void:
	get_tree().paused = false
	for unit in allies + enemies:
		if is_instance_valid(unit):
			unit.queue_free()
	allies.clear()
	enemies.clear()
	player_target_cache = null
	visible_contacts_cache.clear()
	in_garage = true
	if not is_instance_valid(player) or player.is_queued_for_deletion():
		_spawn_player()
	else:
		player.dead = false
		player.hp = player.max_hp
		player.global_position = Vector3.ZERO
		player.rotation = Vector3.ZERO
	paused = true
	game_over = false
	fire_held = false
	move_vector = Vector2.ZERO
	garage_root.visible = true
	arena_root.visible = false
	garage_screen.visible = true
	overlay.visible = false
	get_tree().paused = true
	_refresh_garage()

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
	if not is_instance_valid(camera):
		return
	if in_garage and is_instance_valid(player):
		var garage_focus := player.global_position + Vector3(0, 1.45, 0)
		var garage_view := player.global_position + Vector3(10.5, 5.4, -8.5)
		camera.global_position = camera.global_position.lerp(garage_view, clampf(delta * 2.2, 0.0, 1.0))
		camera.look_at(garage_focus, Vector3.UP)
		return
	var followed: Tank
	if is_instance_valid(player):
		followed = player
	elif not allies.is_empty() and is_instance_valid(allies[0]):
		followed = allies[0]
	else:
		return
	var forward := Vector3(sin(followed.rotation.y), 0, -cos(followed.rotation.y))
	var desired := followed.global_position - forward * 13.5 + Vector3(0, 8.2, 0)
	camera.global_position = camera.global_position.lerp(desired, clampf(delta * 4.8, 0, 1))
	camera.look_at(followed.global_position + Vector3(0, 1.2, 0) + forward * 2.3, Vector3.UP)

func _make_hud() -> void:
	var layer := CanvasLayer.new()
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	ui_root = root
	battle_ui = Control.new()
	battle_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(battle_ui)
	var top := _panel(battle_ui, Vector2(22, 18), Vector2(860, 66), "#121a1d", "#728078")
	var brand := _label("TANK FRONTIER", 22, "#f1ead8")
	brand.position = Vector2(18, 4)
	brand.size = Vector2(235, 28)
	top.add_child(brand)
	var sub := _label("БРОНЕБОЙНЫЕ ОПЕРАЦИИ  /  ПОЛИГОН", 10, "#9fa99e")
	sub.position = Vector2(19, 34)
	sub.size = Vector2(270, 20)
	top.add_child(sub)
	wave_label = _label("OPERATION 01", 15, "#e4c78c")
	wave_label.position = Vector2(300, 17)
	wave_label.size = Vector2(260, 32)
	top.add_child(wave_label)
	capture_score_label = _label("ОЧКИ  СИНИЕ 000   •   000 КРАСНЫЕ", 12, "#f0d7a4")
	capture_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	capture_score_label.position = Vector2(365, 99)
	capture_score_label.size = Vector2(510, 32)
	battle_ui.add_child(capture_score_label)
	status_label = _label("DESTROYED 00", 15, "#e6e9df")
	status_label.position = Vector2(585, 17)
	status_label.size = Vector2(220, 32)
	top.add_child(status_label)
	var hp_panel := _panel(battle_ui, Vector2(22, 96), Vector2(310, 60), "#121a1d", "#56645e")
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
	battle_ui.add_child(target_label)
	reload_label = _label("ГОТОВ К ВЫСТРЕЛУ", 11, "#a8d59b")
	reload_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reload_label.position = Vector2(1050, 526)
	reload_label.size = Vector2(210, 22)
	battle_ui.add_child(reload_label)
	# Minimal four-part reticle remains visible without hiding the target.
	for reticle_piece in [
		[Vector2(631, 345), Vector2(18, 2)],
		[Vector2(651, 325), Vector2(2, 18)],
		[Vector2(651, 367), Vector2(2, 18)],
		[Vector2(655, 345), Vector2(18, 2)]
	]:
		var mark := ColorRect.new()
		mark.position = reticle_piece[0]
		mark.size = reticle_piece[1]
		mark.color = Color(0.91, 0.92, 0.82, 0.82)
		battle_ui.add_child(mark)
	pause_button = _button(battle_ui, "Ⅱ", Vector2(1120, 20), Vector2(130, 58), "#29332f")
	pause_button.add_theme_font_size_override("font_size", 25)
	pause_button.pressed.connect(_toggle_pause)

	joystick_control = JoystickScript.new()
	joystick_control.position = Vector2(34, 500)
	joystick_control.size = Vector2(184, 184)
	battle_ui.add_child(joystick_control)
	joystick_control.connect("movement_changed", func(value: Vector2): move_vector = value)
	var ammo_panel := _panel(battle_ui, Vector2(908, 497), Vector2(340, 48), "#121a1d", "#728078")
	var ap_button := _button(ammo_panel, "AP", Vector2(5, 4), Vector2(100, 40), "#455e47")
	ap_button.add_theme_font_size_override("font_size", 14)
	ap_button.pressed.connect(func(): _select_ammo(0))
	ammo_buttons.append(ap_button)
	var apcr_button := _button(ammo_panel, "APCR", Vector2(117, 4), Vector2(100, 40), "#4d6067")
	apcr_button.add_theme_font_size_override("font_size", 14)
	apcr_button.pressed.connect(func(): _select_ammo(1))
	ammo_buttons.append(apcr_button)
	var he_button := _button(ammo_panel, "HE", Vector2(229, 4), Vector2(100, 40), "#816044")
	he_button.add_theme_font_size_override("font_size", 14)
	he_button.pressed.connect(func(): _select_ammo(2))
	ammo_buttons.append(he_button)
	_refresh_ammo_buttons()
	repair_button = _button(battle_ui, "РЕМКОМПЛЕКТ  +25%", Vector2(908, 558), Vector2(158, 52), "#34473d")
	repair_button.add_theme_font_size_override("font_size", 10)
	repair_button.pressed.connect(_use_repair_kit)
	var fire := _button(battle_ui, "ОГОНЬ", Vector2(1080, 552), Vector2(170, 140), "#c99a51")
	fire.add_theme_font_size_override("font_size", 25)
	fire.add_theme_color_override("font_color", Color("#201b13"))
	fire.button_down.connect(func(): fire_held = true)
	fire.button_up.connect(func(): fire_held = false)
	var timer_panel := _panel(battle_ui, Vector2(940, 18), Vector2(150, 58), "#121a1d", "#728078")
	battle_timer_label = _label("00:00", 22, "#f1ead8")
	battle_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battle_timer_label.position = Vector2(10, 4)
	battle_timer_label.size = Vector2(130, 48)
	timer_panel.add_child(battle_timer_label)
	radar_control = RadarScript.new()
	radar_control.position = Vector2(940, 92)
	radar_control.size = Vector2(190, 145)
	battle_ui.add_child(radar_control)
	var hint := _label("ЛЕВЫЙ СТИК  •  ДВИЖЕНИЕ       СПРАВА  •  НАВЕДЕНИЕ", 11, "#d4d0bd")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.position = Vector2(780, 674)
	hint.size = Vector2(280, 22)
	battle_ui.add_child(hint)

	overlay = ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.04, 0.04, 0.78)
	overlay.visible = false
	root.add_child(overlay)
	var modal := _panel(overlay, Vector2(390, 218), Vector2(500, 285), "#131c1f", "#a38d65")
	overlay_title = _label("ПАУЗА", 30, "#f2ead8")
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_title.position = Vector2(24, 35)
	overlay_title.size = Vector2(452, 54)
	modal.add_child(overlay_title)
	overlay_sub = _label("Бой приостановлен", 15, "#b7c0b4")
	overlay_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_sub.position = Vector2(24, 105)
	overlay_sub.size = Vector2(452, 40)
	modal.add_child(overlay_sub)
	var action := _button(modal, "ПРОДОЛЖИТЬ", Vector2(115, 190), Vector2(270, 58), "#b88a4e")
	action.add_theme_color_override("font_color", Color("#201a12"))
	action.pressed.connect(func():
		if game_over:
			_return_to_garage()
		else:
			_toggle_pause()
	)

func _use_repair_kit() -> void:
	if repair_used or not is_instance_valid(player) or player.dead:
		return
	repair_used = true
	player.hp = mini(player.max_hp, player.hp + int(float(player.max_hp) * 0.25))
	player.track_damage_timer = 0.0
	player.gun_damage_timer = 0.0
	if is_instance_valid(repair_button):
		repair_button.disabled = true
		repair_button.text = "РЕМКОМПЛЕКТ ИСПОЛЬЗОВАН"
	if is_instance_valid(health_fill):
		health_fill.size.x = 276.0 * float(player.hp) / float(player.max_hp)

func _select_ammo(kind: int) -> void:
	selected_ammo = clampi(kind, 0, 2)
	_refresh_ammo_buttons()

func _refresh_ammo_buttons() -> void:
	var names := ["ББ", "ПБ", "ОФ"]
	for i in range(ammo_buttons.size()):
		ammo_buttons[i].text = names[i] + ("  ✓" if i == selected_ammo else "")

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
	overlay_title.text = "ПАУЗА"
	overlay_sub.text = "Бой приостановлен"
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
	style.set_corner_radius_all(14)
	style.shadow_color = Color(0, 0, 0, 0.24)
	style.shadow_size = 7
	style.shadow_offset = Vector2(0, 3)
	style.content_margin_left = 12
	style.content_margin_right = 12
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
	normal.border_color = Color("#52645b")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(12)
	normal.shadow_color = Color(0, 0, 0, 0.2)
	normal.shadow_size = 3
	normal.shadow_offset = Vector2(0, 2)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(fill).lightened(0.13)
	hover.border_color = Color("#9aa995")
	hover.shadow_size = 5
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(fill).darkened(0.2)
	pressed.shadow_size = 0
	var disabled_style := normal.duplicate() as StyleBoxFlat
	disabled_style.bg_color = Color("#202a29")
	disabled_style.border_color = Color("#303b38")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled_style)
	parent.add_child(button)
	return button
