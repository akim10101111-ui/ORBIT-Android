extends Area3D
class_name Projectile3D

var direction := Vector3(0, 0, -1)
var team := 0
var damage := 80
var penetration := 150
var ammo_type := 0
var speed := 54.0
var life := 3.5
var projectile_color := Color("#f4cd7b")
var spent := false

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.22
	collision.shape = shape
	add_child(collision)

	var shell := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.19
	sphere.height = 0.38
	sphere.radial_segments = 12
	shell.mesh = sphere
	var glow := StandardMaterial3D.new()
	glow.albedo_color = projectile_color
	glow.emission_enabled = true
	glow.emission = projectile_color
	glow.emission_energy_multiplier = 1.6
	glow.metallic = 0.25
	shell.material_override = glow
	add_child(shell)
	var tracer := MeshInstance3D.new()
	var tracer_mesh := BoxMesh.new()
	tracer_mesh.size = Vector3(0.045, 0.045, 1.4)
	tracer.mesh = tracer_mesh
	tracer.position.z = 0.7
	tracer.material_override = glow
	add_child(tracer)
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if spent:
		return
	global_position += direction.normalized() * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()

func _on_body_entered(body: Node3D) -> void:
	if spent:
		return
	if body is Tank:
		if body.team != team:
			var penetrated: bool = body.take_hit(damage, penetration, direction, ammo_type)
			if ammo_type == 2:
				_apply_explosion_splash(body)
			elif not penetrated:
				_spawn_ricochet()
		_detonate()
	elif body is StaticBody3D:
		if ammo_type == 2:
			_apply_explosion_splash(null)
		_detonate()

func _apply_explosion_splash(direct_target: Tank) -> void:
	const BLAST_RADIUS := 7.0
	for candidate in get_tree().get_nodes_in_group("tanks"):
		if not is_instance_valid(candidate) or candidate == direct_target or candidate.team == team or candidate.dead:
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < BLAST_RADIUS:
			var falloff := 1.0 - distance / BLAST_RADIUS
			var splash_damage := maxi(1, int(float(damage) * 0.68 * falloff))
			candidate.take_hit(splash_damage, int(float(penetration) * 0.4), direction, 2)

func _spawn_ricochet() -> void:
	var spark := OmniLight3D.new()
	spark.light_color = Color("#ffd18a")
	spark.light_energy = 3.2
	spark.omni_range = 5.5
	get_tree().current_scene.add_child(spark)
	spark.global_position = global_position
	var tween := create_tween()
	tween.tween_property(spark, "light_energy", 0.0, 0.16)
	tween.tween_callback(spark.queue_free)

func _detonate() -> void:
	spent = true
	collision_layer = 0
	collision_mask = 0
	set_deferred("monitoring", false)
	var effect := OmniLight3D.new()
	effect.light_color = projectile_color
	effect.light_energy = 1.8
	effect.omni_range = 4.5
	get_tree().current_scene.add_child(effect)
	effect.global_position = global_position
	var tween := create_tween()
	tween.tween_property(effect, "light_energy", 0.0, 0.22)
	tween.tween_callback(effect.queue_free)
	queue_free()
