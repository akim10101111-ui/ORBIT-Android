extends CharacterBody3D
class_name Tank

signal destroyed(tank)

@export var player_controlled := false
@export var team := 0
@export var hp := 500
@export var move_speed := 9.0
@export var reload_time := 1.3
@export var tank_style := 0

var max_hp := 500
var shot_damage := 80
var tank_name := "ARMORED VEHICLE"
var target: Tank
var move_input := Vector2.ZERO
var aim_direction := Vector3(0, 0, -1)
var reload := 0.0
var dead := false
var turret_pivot: Node3D
var gun_pivot: Node3D
var visual_root: Node3D
var imported_model_loaded := false
var turret_rest_rotation := Vector3.ZERO
var gun_rest_rotation := Vector3.ZERO
var hit_flash := 0.0
var armor_multiplier := 1.0
var ammo_type := 0
var track_damage_timer := 0.0
var gun_damage_timer := 0.0
var running_wheels: Array[Node3D] = []
var capture_goal := Vector3.ZERO
var has_capture_goal := false
var left_track_speed := 0.0
var right_track_speed := 0.0
var hull_yaw_velocity := 0.0
var engine_load := 0.0
var suspension_phase := 0.0
var engine_audio_player: AudioStreamPlayer3D
var cannon_audio_player: AudioStreamPlayer3D
static var engine_loop_stream: AudioStreamWAV
static var cannon_shot_stream: AudioStreamWAV

func _ready() -> void:
	max_hp = maxi(max_hp, hp)
	add_to_group("tanks")
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = 0.35
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(2.75, 1.7, 4.15)
	c.shape = s
	c.position.y = 0.92
	add_child(c)
	_build_vehicle()
	_setup_vehicle_audio()

func _setup_vehicle_audio() -> void:
	if engine_loop_stream == null:
		engine_loop_stream = _make_engine_loop()
	if cannon_shot_stream == null:
		cannon_shot_stream = _make_cannon_shot()
	engine_audio_player = AudioStreamPlayer3D.new()
	engine_audio_player.stream = engine_loop_stream
	engine_audio_player.volume_db = -25.0 if player_controlled else -31.0
	engine_audio_player.max_distance = 74.0
	engine_audio_player.unit_size = 12.0
	engine_audio_player.bus = "Master"
	add_child(engine_audio_player)
	engine_audio_player.play()
	cannon_audio_player = AudioStreamPlayer3D.new()
	cannon_audio_player.stream = cannon_shot_stream
	cannon_audio_player.volume_db = -8.0
	cannon_audio_player.max_distance = 110.0
	cannon_audio_player.unit_size = 18.0
	add_child(cannon_audio_player)

func _make_engine_loop() -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	const SAMPLE_COUNT := 22050
	var bytes := PackedByteArray()
	bytes.resize(SAMPLE_COUNT * 2)
	for i in range(SAMPLE_COUNT):
		var phase := TAU * float(i) / float(SAMPLE_RATE)
		var sample := sin(phase * 43.0) * 0.19 + sin(phase * 86.0) * 0.10 + sin(phase * 129.0) * 0.045
		sample *= 0.78 + 0.22 * sin(phase * 2.0)
		bytes.encode_s16(i * 2, int(clampf(sample, -0.8, 0.8) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = SAMPLE_COUNT
	return stream

func _make_cannon_shot() -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	const SAMPLE_COUNT := 13230
	var bytes := PackedByteArray()
	bytes.resize(SAMPLE_COUNT * 2)
	for i in range(SAMPLE_COUNT):
		var time := float(i) / float(SAMPLE_RATE)
		var envelope := exp(-time * 8.5)
		var low_boom := sin(TAU * (58.0 - time * 24.0) * time)
		var crack := sin(TAU * 930.0 * time) * exp(-time * 34.0)
		var grit := sin(TAU * 1730.0 * time + sin(TAU * 47.0 * time)) * exp(-time * 13.0)
		var sample := (low_boom * 0.62 + crack * 0.21 + grit * 0.13) * envelope
		bytes.encode_s16(i * 2, int(clampf(sample, -0.95, 0.95) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	return stream

func set_move_input(value: Vector2) -> void:
	move_input = value.limit_length(1.0)

func set_aim_direction(value: Vector3) -> void:
	if value.length() > 0.05:
		aim_direction = value.normalized()

func request_fire() -> void:
	if not dead:
		_fire()

func _physics_process(delta: float) -> void:
	if dead:
		return
	reload = maxf(0.0, reload - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	track_damage_timer = maxf(0.0, track_damage_timer - delta)
	gun_damage_timer = maxf(0.0, gun_damage_timer - delta)

	var desired_direction := Vector3.ZERO
	var desired_speed := 0.0
	var input_value := Vector2.ZERO
	if player_controlled:
		var keyboard := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		input_value = move_input if move_input.length() > 0.05 else keyboard
		var throttle := -input_value.y
		var steering := input_value.x
		var damage_factor := 0.58 if track_damage_timer > 0.0 else 1.0
		# Differential steering: each track has its own target speed. Counter-rotating
		# tracks allow a heavy tank to pivot in place; reverse steering is natural.
		var left_target := throttle * move_speed * (1.0 - steering * 0.72) * damage_factor
		var right_target := throttle * move_speed * (1.0 + steering * 0.72) * damage_factor
		if absf(throttle) < 0.035 and absf(steering) > 0.08:
			left_target = -steering * move_speed * 0.42 * damage_factor
			right_target = steering * move_speed * 0.42 * damage_factor
		var track_accel := move_speed * (1.9 if absf(throttle) < 0.04 else 2.45)
		left_track_speed = move_toward(left_track_speed, left_target, track_accel * delta)
		right_track_speed = move_toward(right_track_speed, right_target, track_accel * delta)
		desired_speed = (left_track_speed + right_track_speed) * 0.5
		var differential := (right_track_speed - left_track_speed) / 2.75
		hull_yaw_velocity = move_toward(hull_yaw_velocity, differential * 0.72, delta * 2.2)
		rotation.y += hull_yaw_velocity * delta
		engine_load = move_toward(engine_load, maxf(absf(left_target), absf(right_target)) / maxf(move_speed, 0.1), delta * 1.8)
		desired_direction = -global_transform.basis.z
	else:
		var destination := Vector3.ZERO
		var has_destination := false
		if has_capture_goal:
			var objective_offset := capture_goal - global_position
			objective_offset.y = 0.0
			if objective_offset.length() > 8.5:
				destination = objective_offset
				has_destination = true
		if is_instance_valid(target) and not target.dead:
			var target_offset := target.global_position - global_position
			target_offset.y = 0.0
			var target_distance := target_offset.length()
			# Lead moving targets slightly and let the turret settle before firing.
			var lead_time := minf(target_distance / 105.0, 0.55)
			var predicted_offset := target_offset + target.velocity * lead_time
			predicted_offset.y = target_offset.y
			var desired_aim := predicted_offset.normalized()
			aim_direction = aim_direction.lerp(desired_aim, clampf(delta * 2.8, 0.0, 1.0)).normalized()
			if not has_destination:
				if target_distance > 30.0:
					destination = target_offset
					has_destination = true
				elif target_distance < 14.0:
					destination = -target_offset
					has_destination = true
				else:
					destination = target_offset.rotated(Vector3.UP, 0.65)
					has_destination = true
			if target_distance < 82.0 and reload <= 0.0 and aim_direction.angle_to(desired_aim) < deg_to_rad(4.5):
				_fire()
		if has_destination:
			if destination.length() > 0.1:
				destination = _avoid_obstacles(destination.normalized())
			var desired_heading := atan2(destination.x, -destination.z)
			rotation.y = rotate_toward(rotation.y, desired_heading, delta * (1.45 if track_damage_timer <= 0.0 else 0.8))
			desired_direction = -global_transform.basis.z
			desired_speed = move_speed * (0.58 if track_damage_timer > 0.0 else 1.0)
		else:
			desired_direction = -global_transform.basis.z
			desired_speed = 0.0

	# Resolve velocity in the tank's local track axes. Strong lateral grip prevents
	# character-like sideways sliding while retaining a little momentum on turns.
	var forward := -global_transform.basis.z
	var right := global_transform.basis.x
	var longitudinal_speed := velocity.dot(forward)
	var lateral_speed := velocity.dot(right)
	var acceleration := move_speed * (2.1 if player_controlled else 2.6)
	var target_longitudinal := desired_speed
	if not player_controlled and desired_direction.length() > 0.1:
		target_longitudinal = desired_speed
	longitudinal_speed = move_toward(longitudinal_speed, target_longitudinal, acceleration * delta)
	var lateral_grip := 1.0 - exp(-delta * (7.5 if is_on_floor() else 2.0))
	lateral_speed = lerpf(lateral_speed, 0.0, lateral_grip)
	velocity.x = forward.x * longitudinal_speed + right.x * lateral_speed
	velocity.z = forward.z * longitudinal_speed + right.z * lateral_speed
	velocity.y -= 24.0 * delta
	move_and_slide()

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if is_instance_valid(engine_audio_player):
		engine_audio_player.pitch_scale = clampf(0.78 + engine_load * 0.62 + horizontal_speed * 0.012, 0.72, 1.65)
		engine_audio_player.volume_db = (-26.0 if player_controlled else -33.0) + engine_load * 4.0
	var track_motion := maxf(absf(left_track_speed), absf(right_track_speed)) if player_controlled else horizontal_speed
	if track_motion > 0.08:
		var forward_wheel_speed := velocity.dot(-global_transform.basis.z)
		for wheel in running_wheels:
			if is_instance_valid(wheel):
				var wheel_speed := forward_wheel_speed
				if player_controlled:
					var wheel_side := to_local(wheel.global_position).x
					wheel_speed = left_track_speed if wheel_side < 0.0 else right_track_speed
				wheel.rotation.x += wheel_speed * delta / 0.34
	if is_instance_valid(turret_pivot):
		var aim_horizontal := Vector3(aim_direction.x, 0.0, aim_direction.z)
		if aim_horizontal.length() > 0.05:
			var yaw := atan2(aim_horizontal.x, -aim_horizontal.z)
			turret_pivot.rotation.y = turret_rest_rotation.y + wrapf(yaw - rotation.y - PI, -PI, PI)
		if is_instance_valid(gun_pivot):
			var elevation := atan2(aim_direction.y, maxf(aim_horizontal.length(), 0.05))
			gun_pivot.rotation.x = gun_rest_rotation.x + clampf(elevation, deg_to_rad(-10.0), deg_to_rad(18.0))

func _avoid_obstacles(desired: Vector3) -> Vector3:
	var forward := -global_transform.basis.z
	var origin := global_position + Vector3(0.0, 0.95, 0.0)
	var space := get_world_3d().direct_space_state
	var forward_query := PhysicsRayQueryParameters3D.create(origin, origin + forward * 7.5, 1)
	forward_query.exclude = [get_rid()]
	forward_query.collide_with_areas = false
	if space.intersect_ray(forward_query).is_empty():
		return desired
	var left_dir := forward.rotated(Vector3.UP, -0.72).normalized()
	var right_dir := forward.rotated(Vector3.UP, 0.72).normalized()
	var left_query := PhysicsRayQueryParameters3D.create(origin, origin + left_dir * 7.0, 1)
	var right_query := PhysicsRayQueryParameters3D.create(origin, origin + right_dir * 7.0, 1)
	left_query.exclude = [get_rid()]
	right_query.exclude = [get_rid()]
	left_query.collide_with_areas = false
	right_query.collide_with_areas = false
	var left_clear := space.intersect_ray(left_query).is_empty()
	var right_clear := space.intersect_ray(right_query).is_empty()
	if left_clear and right_clear:
		return left_dir if left_dir.dot(desired) > right_dir.dot(desired) else right_dir
	if left_clear:
		return left_dir
	if right_clear:
		return right_dir
	# Both shoulders are blocked: rotate toward the side that best opens the route.
	return forward.rotated(Vector3.UP, 1.05 if desired.dot(right_dir) > desired.dot(left_dir) else -1.05)

func _fire() -> void:
	if reload > 0.0 or dead:
		return
	reload = reload_time * (1.45 if gun_damage_timer > 0.0 else 1.0)
	if is_instance_valid(cannon_audio_player):
		cannon_audio_player.play()
	var shell := preload("res://projectile_3d.gd").new()
	shell.team = team
	shell.ammo_type = ammo_type
	shell.damage = shot_damage
	shell.penetration = 150
	if ammo_type == 1:
		shell.damage = int(float(shot_damage) * 0.9)
		shell.penetration = 225
		shell.speed = 112.0
		shell.projectile_color = Color("#d8e6e9") if team == 0 else Color("#ffc0a5")
	elif ammo_type == 2:
		shell.damage = int(float(shot_damage) * 1.55)
		shell.penetration = 62
		shell.projectile_color = Color("#f3a75d") if team == 0 else Color("#ff8b67")
	else:
		shell.projectile_color = Color("#f4cd7b") if team == 0 else Color("#ff967b")
	shell.direction = aim_direction.normalized()
	get_tree().current_scene.add_child(shell)
	var muzzle_origin := global_position + Vector3(0, 1.75, 0) + aim_direction.normalized() * 2.8
	if is_instance_valid(gun_pivot):
		muzzle_origin = gun_pivot.global_position + aim_direction.normalized() * 3.25
		var rest_z := gun_pivot.position.z
		var recoil_tween := create_tween()
		recoil_tween.tween_property(gun_pivot, "position:z", rest_z + 0.13, 0.045)
		recoil_tween.tween_property(gun_pivot, "position:z", rest_z, 0.16)
	shell.global_position = muzzle_origin
	var flash := OmniLight3D.new()
	flash.light_color = shell.projectile_color
	flash.light_energy = 2.5
	flash.omni_range = 4.5
	get_tree().current_scene.add_child(flash)
	flash.global_position = shell.global_position
	var muzzle := MeshInstance3D.new()
	var muzzle_mesh := SphereMesh.new()
	muzzle_mesh.radius = 0.28
	muzzle_mesh.height = 0.56
	muzzle.mesh = muzzle_mesh
	var muzzle_material := StandardMaterial3D.new()
	muzzle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	muzzle_material.albedo_color = Color(1.0, 0.72, 0.34, 0.82)
	muzzle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	muzzle_material.emission_enabled = true
	muzzle_material.emission = shell.projectile_color
	muzzle_material.emission_energy_multiplier = 3.0
	muzzle.material_override = muzzle_material
	get_tree().current_scene.add_child(muzzle)
	muzzle.global_position = shell.global_position
	muzzle.look_at(muzzle.global_position + aim_direction.normalized(), Vector3.UP)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(flash, "light_energy", 0.0, 0.12)
	tween.tween_property(muzzle, "scale", Vector3(1.8, 1.8, 1.8), 0.12)
	tween.tween_property(muzzle_material, "albedo_color:a", 0.0, 0.12)
	tween.chain().tween_callback(flash.queue_free)
	tween.tween_callback(muzzle.queue_free)

func take_hit(amount: int, penetration: int, shell_direction: Vector3, incoming_ammo: int = 0) -> bool:
	if dead:
		return false
	var source_direction := -shell_direction.normalized()
	var local_source := global_transform.basis.inverse() * source_direction
	# Impact zone changes armor: frontal glacis, side plates and weaker rear armor.
	var armor_value := 130.0
	var facing_component := 0.0
	if absf(local_source.z) >= absf(local_source.x):
		if local_source.z < 0.0:
			armor_value = 130.0
		else:
			armor_value = 48.0
		facing_component = absf(local_source.z)
	else:
		armor_value = 82.0
		facing_component = absf(local_source.x)
	var impact_angle := rad_to_deg(acos(clampf(facing_component, 0.0, 1.0)))
	# AP normalizes more than APCR; HE does not ricochet.
	var normalization := 5.0 if incoming_ammo == 0 else 2.0
	var effective_angle := maxf(0.0, impact_angle - normalization)
	if incoming_ammo != 2 and impact_angle >= 70.0:
		hit_flash = 0.12
		return false
	var effective_armor := armor_value * armor_multiplier / maxf(0.34, cos(deg_to_rad(effective_angle)))
	var rolled_penetration := float(penetration) * randf_range(0.95, 1.05)
	if incoming_ammo != 2 and rolled_penetration < effective_armor * 0.72:
		hit_flash = 0.12
		return false
	var final_damage := maxi(1, int(round(float(amount) * randf_range(0.75, 1.25))))
	if incoming_ammo == 2:
		if penetration < effective_armor:
			final_damage = maxi(1, int(float(amount) * 0.38))
	elif rolled_penetration < effective_armor * 0.65:
		final_damage = maxi(1, int(float(amount) * 0.14))
	elif rolled_penetration < effective_armor:
		final_damage = maxi(1, int(float(amount) * 0.48))
	elif rolled_penetration > effective_armor * 1.35:
		final_damage = int(float(amount) * 1.12)
	hp = maxi(0, hp - final_damage)
	hit_flash = 0.22
	# Penetrating hits can damage running gear or the gun, changing handling.
	if randf() < 0.14:
		track_damage_timer = 4.0
	elif randf() < 0.12:
		gun_damage_timer = 5.0
	if hp <= 0:
		dead = true
		if is_instance_valid(engine_audio_player):
			engine_audio_player.stop()
		destroyed.emit(self)
		queue_free()
	return true

func take_damage(amount: int) -> void:
	take_hit(amount, 999, Vector3(0, 0, 1), 0)

func _build_vehicle() -> void:
	var model_paths := [
		"res://assets/vehicles/t34_85.fbx",
		"res://assets/vehicles/is_2.fbx",
		"res://assets/vehicles/kv2.fbx"
	]
	var model_resource: Resource = load(model_paths[clampi(tank_style, 0, 2)])
	if model_resource == null:
		push_error("Unable to load imported vehicle scene: " + model_paths[clampi(tank_style, 0, 2)])
		_build_fallback_vehicle()
		return
	if model_resource is PackedScene:
		visual_root = (model_resource as PackedScene).instantiate() as Node3D
		if is_instance_valid(visual_root):
			visual_root.name = "ImportedVehicle"
			add_child(visual_root)
			turret_pivot = visual_root.find_child("Turret", true, false) as Node3D
			if not is_instance_valid(turret_pivot):
				turret_pivot = visual_root.find_child("gunRoot", true, false) as Node3D
			gun_pivot = visual_root.find_child("Gun", true, false) as Node3D
			if is_instance_valid(turret_pivot):
				turret_rest_rotation = turret_pivot.rotation
			if is_instance_valid(gun_pivot):
				gun_rest_rotation = gun_pivot.rotation
			var bounds := _measure_visual_bounds(visual_root, Transform3D.IDENTITY)
			if bounds.size.z > 0.1:
				var model_scale := 7.2 / bounds.size.z
				model_scale = clampf(model_scale, 0.35, 2.5)
				visual_root.scale = Vector3.ONE * model_scale
				visual_root.position.y = -bounds.position.y * model_scale
				# PanzerWar vehicle meshes use Unity's +Z forward; Godot uses -Z.
				visual_root.rotation.y = PI
				var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
				if collision and collision.shape is BoxShape3D:
					(collision.shape as BoxShape3D).size = Vector3(bounds.size.x, bounds.size.y, bounds.size.z) * model_scale * 0.88
					collision.position.y = (bounds.position.y + bounds.size.y * 0.5) * model_scale
			_apply_vehicle_materials(visual_root)
			running_wheels.clear()
			for gear_node in visual_root.find_children("*", "Node3D", true, false):
				var gear_name := gear_node.name.to_lower()
				if "wheel" in gear_name or "roadroller" in gear_name or "road_wheel" in gear_name:
					running_wheels.append(gear_node as Node3D)
			if is_instance_valid(turret_pivot):
				imported_model_loaded = true
				print("VEHICLE_MODEL_SOURCE=FBX | ", tank_name, " | turret=", turret_pivot.name, " | gun=", is_instance_valid(gun_pivot))
				return
			push_error("Imported tank model has no rotating turret node: " + model_paths[clampi(tank_style, 0, 2)])
			visual_root.queue_free()
			visual_root = null
	else:
		push_error("Imported vehicle is not a PackedScene: " + model_paths[clampi(tank_style, 0, 2)])
	_build_fallback_vehicle()

func _measure_visual_bounds(node: Node3D, parent_transform: Transform3D) -> AABB:
	var current_transform := parent_transform * node.transform
	var result := AABB()
	var has_bounds := false
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		result = current_transform * (node as MeshInstance3D).get_aabb()
		has_bounds = true
	for child in node.get_children():
		if child is Node3D:
			var child_bounds := _measure_visual_bounds(child as Node3D, current_transform)
			if child_bounds.size.length() > 0.001:
				result = result.merge(child_bounds) if has_bounds else child_bounds
				has_bounds = true
	return result

func _apply_vehicle_materials(root: Node) -> void:
	if not is_instance_valid(root):
		return
	var hull_color := Color("#687b55") if team == 0 else Color("#885e4e")
	if tank_style == 1:
		hull_color = Color("#827252") if team == 0 else Color("#956953")
	elif tank_style == 2:
		hull_color = Color("#5e716b") if team == 0 else Color("#8b625a")
	for item in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := item as MeshInstance3D
		if not mesh_instance or not mesh_instance.mesh:
			continue
		var part_name := mesh_instance.name.to_lower()
		var part_color := hull_color
		if "track" in part_name or "wheel" in part_name:
			part_color = Color("#303630")
		elif "gun" in part_name or "barrel" in part_name:
			part_color = hull_color.lightened(0.12)
		for surface in range(mesh_instance.mesh.get_surface_count()):
			var source_material := mesh_instance.get_active_material(surface)
			var material := StandardMaterial3D.new()
			if source_material is StandardMaterial3D:
				material = (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
			# Preserve authored albedo, normal and roughness maps from the imported tank.
			if material.albedo_texture == null:
				material.albedo_color = part_color
			else:
				material.albedo_color = Color("#dce0d4") if team == 0 else Color("#e0c9bd")
			if material.albedo_texture == null:
				material.roughness = 0.9 if "track" in part_name or "wheel" in part_name else 0.76
				material.metallic = 0.28 if "track" in part_name or "wheel" in part_name else 0.16
			mesh_instance.set_surface_override_material(surface, material)

func _build_fallback_vehicle() -> void:
	var hull := Color("#657d50") if team == 0 else Color("#8a5947")
	if tank_style == 1:
		hull = Color("#8b7651") if team == 0 else Color("#9a6851")
	elif tank_style == 2:
		hull = Color("#64736c") if team == 0 else Color("#8e665c")
	var body_mat := _mat(hull, 0.82)
	var dark := _mat(hull.darkened(0.43), 0.95)
	var light := _mat(hull.lightened(0.2), 0.75)
	var rubber := _mat(Color("#171d1b"), 1.0)
	var steel := _mat(Color("#414a44"), 0.78)
	var metal := _mat(Color("#929b8e"), 0.6)
	var glass := _mat(Color("#344f51"), 0.25)

	# Large track units with separate tread links and road wheels.
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.48, 0.9, 3.95), Vector3(side * 1.23, 0.52, 0), rubber)
		_box(self, Vector3(0.08, 0.76, 3.62), Vector3(side * 1.49, 0.54, 0), steel)
		for i in range(17):
			var z := -1.78 + float(i) * 0.222
			_box(self, Vector3(0.12, 0.085, 0.16), Vector3(side * 1.5, 0.97, z), metal if i % 3 == 0 else dark)
			_box(self, Vector3(0.12, 0.085, 0.16), Vector3(side * 1.5, 0.12, z), dark)
		for i in range(5):
			var wz := -1.35 + float(i) * 0.675
			var wheel_pivot := Node3D.new()
			wheel_pivot.position = Vector3(side * 1.46, 0.52, wz)
			add_child(wheel_pivot)
			running_wheels.append(wheel_pivot)
			_cylinder(wheel_pivot, 0.34, 0.18, 20, Vector3.ZERO, steel, Vector3(0, 0, PI / 2))
			_cylinder(wheel_pivot, 0.17, 0.195, 20, Vector3(side * 0.015, 0, 0), metal, Vector3(0, 0, PI / 2))
			_cylinder(wheel_pivot, 0.065, 0.205, 16, Vector3(side * 0.025, 0, 0), dark, Vector3(0, 0, PI / 2))

	# Class-specific proportions remain available if a licensed mesh cannot be imported.
	var hull_size := Vector3(2.28, 0.72, 3.38)
	var glacis_size := Vector3(2.06, 0.22, 1.0)
	var deck_size := Vector3(1.94, 0.22, 0.82)
	var turret_size := Vector3(1.72, 0.56, 1.9)
	var turret_height := 1.48
	var barrel_len := 2.7
	if tank_style == 1:
		hull_size = Vector3(2.48, 0.86, 3.72)
		glacis_size = Vector3(2.28, 0.3, 1.15)
		deck_size = Vector3(2.12, 0.28, 0.92)
		turret_size = Vector3(1.92, 0.68, 2.05)
		turret_height = 1.58
		barrel_len = 2.35
	elif tank_style == 2:
		hull_size = Vector3(2.2, 0.68, 3.58)
		glacis_size = Vector3(2.02, 0.2, 1.08)
		deck_size = Vector3(1.9, 0.2, 0.8)
		turret_size = Vector3(1.98, 0.86, 2.12)
		turret_height = 1.52
		barrel_len = 2.55
	# Main hull, glacis, rear deck, exhaust vents and fenders.
	_box(self, hull_size, Vector3(0, 1.0, 0.02), body_mat)
	_box(self, glacis_size, Vector3(0, 1.37, -1.12), light).rotation.x = deg_to_rad(-11)
	_box(self, deck_size, Vector3(0, 1.36, 1.18), dark)
	for i in range(5):
		_box(self, Vector3(0.08, 0.035, 0.48), Vector3(-0.45 + float(i) * 0.22, 1.49, 1.16), steel)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.28, 0.12, 3.65), Vector3(side * 1.12, 1.07, 0), dark)
		_box(self, Vector3(0.16, 0.13, 0.12), Vector3(side * 0.82, 1.08, -1.73), _mat(Color("#e1c47b"), 0.3))
		_box(self, Vector3(0.08, 0.06, 0.13), Vector3(side * 0.82, 1.08, -1.79), _mat(Color("#fff1c1"), 0.2))
		_box(self, Vector3(0.12, 0.2, 0.72), Vector3(side * 1.16, 1.2, -0.9), light)

	# Turret is a separate pivot and rotates independently from the hull.
	turret_pivot = Node3D.new()
	turret_pivot.position = Vector3(0, turret_height, -0.08)
	turret_rest_rotation.y = PI
	add_child(turret_pivot)
	_cylinder(turret_pivot, turret_size.x * 0.53, 0.22, 32, Vector3.ZERO, dark)
	_cylinder(turret_pivot, turret_size.x * 0.46, 0.14, 32, Vector3(0, 0.14, 0), metal)
	if tank_style == 2:
		# KV-2 keeps its unmistakable tall, box-shaped assault turret.
		_box(turret_pivot, turret_size, Vector3(0, 0.38, 0.17), body_mat)
	else:
		# Rounded cast turret silhouette for T-34-85 and IS-2.
		var rounded_turret := MeshInstance3D.new()
		var rounded_mesh := SphereMesh.new()
		rounded_mesh.radius = 0.5
		rounded_mesh.height = 1.0
		rounded_mesh.radial_segments = 28
		rounded_mesh.rings = 14
		rounded_turret.mesh = rounded_mesh
		rounded_turret.scale = Vector3(turret_size.x * 0.98, turret_size.y * 0.82, turret_size.z * 0.92)
		rounded_turret.position = Vector3(0, 0.39, 0.17)
		rounded_turret.material_override = body_mat
		turret_pivot.add_child(rounded_turret)
	_box(turret_pivot, Vector3(turret_size.x * 0.78, 0.12, 0.42), Vector3(0, 0.68, -0.48), light).rotation.x = deg_to_rad(-8)
	# Independent elevation pivot: the gun now raises and lowers separately from the turret.
	gun_pivot = Node3D.new()
	gun_pivot.position = Vector3(0, 0.47, -0.94)
	turret_pivot.add_child(gun_pivot)
	gun_rest_rotation = Vector3.ZERO
	_box(gun_pivot, Vector3(0.52, 0.42, 0.32), Vector3.ZERO, dark)
	# Gun barrel, muzzle brake and mantlet.
	var barrel_center := -barrel_len * 0.5 - 0.02
	_cylinder(gun_pivot, 0.145 if tank_style == 0 else (0.235 if tank_style == 2 else 0.19), barrel_len, 24, Vector3(0, 0, barrel_center), metal, Vector3(PI / 2, 0, 0))
	var muzzle_z := (-3.72 if tank_style != 1 else -3.31) + 0.94
	_cylinder(gun_pivot, 0.205 if tank_style != 2 else 0.29, 0.34, 20, Vector3(0, 0, muzzle_z), dark, Vector3(PI / 2, 0, 0))
	_box(gun_pivot, Vector3(0.38, 0.12, 0.33), Vector3(0, 0, muzzle_z - 0.12), dark)
	# Commander hatch, optics, armor blocks and insignia.
	_cylinder(turret_pivot, 0.27, 0.13, 20, Vector3(0, 0.72, 0.39), dark)
	_cylinder(turret_pivot, 0.18, 0.12, 20, Vector3(0, 0.81, 0.39), light)
	_box(turret_pivot, Vector3(0.08, 0.05, 0.18), Vector3(0, 0.91, 0.39), glass)
	for side in [-1.0, 1.0]:
		_box(turret_pivot, Vector3(0.22, 0.14, 0.42), Vector3(side * 0.64, 0.53, 0.52), dark)
		_box(turret_pivot, Vector3(0.11, 0.1, 0.12), Vector3(side * 0.82, 0.37, -0.28), metal)
	_box(turret_pivot, Vector3(0.48, 0.055, 0.22), Vector3(0, 0.69, 0.84), dark)
	_box(turret_pivot, Vector3(0.22, 0.04, 0.08), Vector3(0, 0.73, 0.85), _mat(Color("#d8c28e"), 0.5))

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.position = pos
	item.material_override = material
	parent.add_child(item)
	return item

func _cylinder(parent: Node3D, radius: float, height: float, segments: int, pos: Vector3, material: Material, rotation_value: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	item.mesh = mesh
	item.position = pos
	item.rotation = rotation_value
	item.material_override = material
	parent.add_child(item)
	return item

func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var item := StandardMaterial3D.new()
	item.albedo_color = color
	item.roughness = roughness
	return item
