extends Area3D
class_name Projectile3D

var direction := Vector3(0, 0, -1)
var team := 0
var damage := 80
var penetration := 150
var ammo_type := 0
var speed := 54.0
var shell_gravity := 1.8
var shell_velocity := Vector3.ZERO
var life := 3.5
var projectile_color := Color("#f4cd7b")
var spent := false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = false
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.12
	collision.shape = shape
	add_child(collision)

	# A compact metallic shell with a bright tracer, not a floating glowing ball.
	var shell := MeshInstance3D.new()
	var shell_mesh := CylinderMesh.new()
	shell_mesh.top_radius = 0.075
	shell_mesh.bottom_radius = 0.105
	shell_mesh.height = 0.52
	shell_mesh.radial_segments = 12
	shell.mesh = shell_mesh
	shell.rotation.x = PI * 0.5
	var metal := StandardMaterial3D.new()
	metal.albedo_color = projectile_color
	metal.metallic = 0.72
	metal.roughness = 0.24
	metal.emission_enabled = true
	metal.emission = projectile_color
	metal.emission_energy_multiplier = 0.75
	shell.material_override = metal
	add_child(shell)
	var nose := MeshInstance3D.new()
	var nose_mesh := SphereMesh.new()
	nose_mesh.radius = 0.09
	nose_mesh.height = 0.16
	nose.mesh = nose_mesh
	nose.position.z = -0.24
	nose.material_override = metal
	add_child(nose)
	var tracer := MeshInstance3D.new()
	var tracer_mesh := BoxMesh.new()
	tracer_mesh.size = Vector3(0.035, 0.035, 1.15)
	tracer.mesh = tracer_mesh
	tracer.position.z = 0.82
	tracer.material_override = metal
	add_child(tracer)
	if direction.length() > 0.05:
		shell_velocity = direction.normalized() * speed
		look_at(global_position + direction.normalized(), Vector3.UP)

func _physics_process(delta: float) -> void:
	if spent:
		return
	var from := global_position
	shell_velocity.y -= shell_gravity * delta
	direction = shell_velocity.normalized()
	var to := from + shell_velocity * delta
	# Ray step prevents high-speed AP/APCR shells tunnelling through tanks between frames.
	var excluded: Array[RID] = [get_rid()]
	var resolved_step := false
	for attempt in range(5):
		var query := PhysicsRayQueryParameters3D.create(from, to, 1)
		query.exclude = excluded
		query.collide_with_areas = false
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			global_position = to
			resolved_step = true
			break
		var body := hit.get("collider") as Node3D
		if body is Tank and body.team == team:
			excluded.append(body.get_rid())
			continue
		global_position = hit.position
		_handle_impact(body)
		resolved_step = true
		break
	if not resolved_step:
		global_position = to
		if direction.length() > 0.05:
			look_at(global_position + direction, Vector3.UP)
	life -= delta
	if life <= 0.0:
		queue_free()

func _on_body_entered(body: Node3D) -> void:
	if not spent:
		_handle_impact(body)

func _handle_impact(body: Node3D) -> void:
	if spent:
		return
	if body is Tank:
		if body.team != team:
			var penetrated: bool = body.take_hit(damage, penetration, direction, ammo_type)
			if ammo_type == 2:
				_apply_explosion_splash(body)
			elif not penetrated:
				_spawn_ricochet()
			else:
				_spawn_impact_effect(global_position, Color("#f3c77a"), false)
	elif body is StaticBody3D:
		if ammo_type == 2:
			_apply_explosion_splash(null)
			_spawn_impact_effect(global_position, Color("#f39a58"), true)
		else:
			_spawn_impact_effect(global_position, Color("#c4c9bf"), false)
	_detonate()

func _apply_explosion_splash(direct_target: Tank) -> void:
	const BLAST_RADIUS := 7.0
	for candidate in get_tree().get_nodes_in_group("tanks"):
		if not is_instance_valid(candidate) or candidate == direct_target or candidate.team == team or candidate.dead:
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance >= BLAST_RADIUS:
			continue
		# Buildings and terrain block blast damage instead of allowing HE through walls.
		var blast_query := PhysicsRayQueryParameters3D.create(global_position, candidate.global_position + Vector3(0, 0.8, 0), 1)
		blast_query.exclude = [get_rid()]
		blast_query.collide_with_areas = false
		var blast_hit := get_world_3d().direct_space_state.intersect_ray(blast_query)
		if blast_hit.is_empty() or blast_hit.get("collider") != candidate:
			continue
		var falloff := 1.0 - distance / BLAST_RADIUS
		var splash_damage := maxi(1, int(float(damage) * 0.68 * falloff))
		candidate.take_hit(splash_damage, int(float(penetration) * 0.4), direction, 2)

func _spawn_ricochet() -> void:
	_spawn_impact_effect(global_position, Color("#ffd18a"), false)

func _spawn_impact_effect(at: Vector3, tint: Color, heavy: bool) -> void:
	var flash := OmniLight3D.new()
	flash.light_color = tint
	flash.light_energy = 4.0 if heavy else 2.4
	flash.omni_range = 7.0 if heavy else 3.8
	get_tree().current_scene.add_child(flash)
	flash.global_position = at
	var burst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.34 if heavy else 0.19
	sphere.height = sphere.radius * 2.0
	burst.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint.r, tint.g, tint.b, 0.72)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 1.8
	burst.material_override = material
	get_tree().current_scene.add_child(burst)
	burst.global_position = at
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(flash, "light_energy", 0.0, 0.24 if heavy else 0.14)
	tween.tween_property(burst, "scale", Vector3.ONE * (2.8 if heavy else 1.65), 0.24 if heavy else 0.14)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.24 if heavy else 0.14)
	tween.chain().tween_callback(flash.queue_free)
	tween.tween_callback(burst.queue_free)

func _detonate() -> void:
	spent = true
	collision_layer = 0
	collision_mask = 0
	set_deferred("monitoring", false)
	queue_free()
