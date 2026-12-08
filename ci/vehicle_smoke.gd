extends SceneTree

const TankScript = preload("res://tank.gd")

func _initialize() -> void:
	call_deferred("_run_vehicle_tests")

func _run_vehicle_tests() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var names := ["T-34-85", "ИС-2", "КВ-2"]
	for style in range(3):
		var tank: Tank = TankScript.new()
		tank.tank_style = style
		tank.tank_name = names[style]
		world.add_child(tank)
		await process_frame
		if not tank.imported_model_loaded:
			push_error("VEHICLE_TEST_FAILED: real FBX model did not load for " + names[style])
			quit(1)
			return
		if not is_instance_valid(tank.turret_pivot) or not is_instance_valid(tank.gun_pivot):
			push_error("VEHICLE_TEST_FAILED: turret or gun pivot missing for " + names[style])
			quit(1)
			return
		print("VEHICLE_TEST_PASS: ", names[style], " | turret and gun pivots active")
		tank.queue_free()
		await process_frame
	world.queue_free()
	await process_frame
	quit()
