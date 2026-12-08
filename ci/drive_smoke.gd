extends SceneTree

const TankScript = preload("res://tank.gd")

func _initialize() -> void:
	call_deferred("_run_drive_tests")

func _run_drive_tests() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(300.0, 0.5, 300.0)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.25
	floor_body.add_child(floor_shape)
	world.add_child(floor_body)

	var tank: Tank = TankScript.new()
	tank.player_controlled = true
	tank.tank_style = 0
	tank.move_speed = 9.0
	world.add_child(tank)
	await process_frame
	await physics_frame

	tank.set_move_input(Vector2(0.0, -1.0))
	for frame in range(120):
		await physics_frame
	var forward_distance := -tank.global_position.z
	if forward_distance < 5.0:
		push_error("DRIVE_TEST_FAILED: forward track drive distance %.2f" % forward_distance)
		quit(1)
		return

	tank.set_move_input(Vector2(0.0, 1.0))
	for frame in range(90):
		await physics_frame
	var reverse_distance := tank.global_position.z
	var reverse_speed := tank.velocity.dot(-tank.global_transform.basis.z)
	if reverse_speed > -1.0:
		push_error("DRIVE_TEST_FAILED: reverse track velocity %.2f m/s" % reverse_speed)
		quit(1)
		return

	tank.set_move_input(Vector2(1.0, 0.0))
	var initial_heading := tank.rotation.y
	for frame in range(75):
		await physics_frame
	var pivot_rotation := absf(wrapf(tank.rotation.y - initial_heading, -PI, PI))
	if pivot_rotation < 0.25:
		push_error("DRIVE_TEST_FAILED: neutral differential pivot turn %.3f" % pivot_rotation)
		quit(1)
		return

	print("DRIVE_TEST_PASS: forward %.1fm | reverse %.1fm | pivot %.2frad" % [forward_distance, reverse_distance, pivot_rotation])
	tank.queue_free()
	world.queue_free()
	await process_frame
	quit()
