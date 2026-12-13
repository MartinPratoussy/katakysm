extends SceneTree

const PlayerController := preload("res://scripts/player_controller.gd")
const TornadoController := preload("res://scripts/tornado_controller.gd")
const DestructibleBuilding := preload("res://scripts/destructible_building.gd")

var failures: Array[String] = []
var checks := 0

func _init() -> void:
	test_fall_damage()
	test_debris_damage()
	test_health_clamp_and_defeat()
	test_player_reset()
	test_mouse_look()
	test_durations_and_presets()
	test_phase_transitions()
	test_staged_collapse()

	if failures.is_empty():
		print("SMOKE PASS: %d checks passed" % checks)
		quit(0)
	else:
		for failure in failures:
			push_error("SMOKE FAIL: " + failure)
		print("SMOKE FAIL: %d of %d checks failed" % [failures.size(), checks])
		quit(1)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)

func test_fall_damage() -> void:
	check(PlayerController.fall_damage(3.0) == 0.0, "3m fall must deal 0 damage")
	check(PlayerController.fall_damage(3.1) == 10.0, "fall over 3m must deal 10 damage for first additional meter")
	check(PlayerController.fall_damage(4.0) == 10.0, "4m fall must deal 10 damage")
	check(PlayerController.fall_damage(5.0) == 20.0, "5m fall must deal 20 damage")

func test_debris_damage() -> void:
	check(PlayerController.debris_damage(8.0) == 0.0, "8m/s debris must deal 0 damage")
	check(PlayerController.debris_damage(8.01) == 15.0, "debris over 8m/s must deal 15 damage")

func test_health_clamp_and_defeat() -> void:
	var player := CharacterBody3D.new()
	player.set_script(PlayerController)
	var health_before: float = player.health
	check(health_before == 100.0, "player must start at 100 HP")
	player.apply_damage(140.0)
	check(player.health == 0.0, "health must clamp to 0")
	check(player.play_active == false, "defeat must stop gameplay")
	player.apply_damage(50.0)
	check(player.health == 0.0, "post-defeat damage must not change health")
	player.free()

func test_player_reset() -> void:
	var player := CharacterBody3D.new()
	player.set_script(PlayerController)
	get_root().add_child(player)
	player.apply_damage(25.0)
	player.reset_run(Vector3(2.0, 1.0, 3.0))
	check(player.health == 100.0, "new run must restore full health")
	check(player.play_active, "new run must reactivate the player")
	check(player.position == Vector3(2.0, 1.0, 3.0), "new run must restore spawn position")
	player.free()

func test_mouse_look() -> void:
	var player := CharacterBody3D.new()
	player.set_script(PlayerController)
	get_root().add_child(player)
	player.head = Node3D.new()
	player.add_child(player.head)
	var previous_mouse_mode := Input.mouse_mode

	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(100.0, 25.0)
	player.handle_mouse_motion(motion.relative, true)
	check(is_equal_approx(player.rotation.y, -0.2), "captured horizontal mouse motion must rotate player yaw")
	check(is_equal_approx(player.head.rotation.x, -0.05), "captured vertical mouse motion must rotate camera pitch")

	motion.relative = Vector2(0.0, 100000.0)
	player.handle_mouse_motion(motion.relative, true)
	check(player.head.rotation.x >= deg_to_rad(-89.0), "camera pitch must clamp at -89 degrees")

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var yaw_before := player.rotation.y
	player.handle_mouse_motion(motion.relative, false)
	check(is_equal_approx(player.rotation.y, yaw_before), "visible cursor must not rotate the camera")
	Input.mouse_mode = previous_mouse_mode
	player.free()

func test_durations_and_presets() -> void:
	var tornado := TornadoController.new()
	tornado.configure("Easy")
	check(tornado.duration == 60.0, "Easy duration must be 60 seconds")
	tornado.configure("Normal")
	check(tornado.duration == 90.0, "Normal duration must be 90 seconds")
	tornado.configure("Hard")
	check(tornado.duration == 120.0, "Hard duration must be 120 seconds")
	check(tornado.wind_multiplier == 1.35, "Hard wind multiplier must be 1.35")
	tornado.configure("Unknown")
	check(tornado.preset_name == "Normal", "unknown preset must fall back to Normal")
	check(tornado.duration == 90.0, "unknown preset fallback duration must be 90 seconds")
	tornado.free()

func test_phase_transitions() -> void:
	var tornado := TornadoController.new()
	check(tornado.get_phase_at(0.0, 60.0) == "FORMING", "Easy start must be FORMING")
	check(tornado.get_phase_at(9.99, 60.0) == "FORMING", "Easy forming boundary must hold")
	check(tornado.get_phase_at(10.0, 60.0) == "PEAK", "Easy peak must begin at 1/6")
	check(tornado.get_phase_at(49.99, 60.0) == "PEAK", "Easy peak must hold before 5/6")
	check(tornado.get_phase_at(50.0, 60.0) == "DISSIPATION", "Easy dissipation must begin at 5/6")
	check(tornado.get_phase_at(60.0, 60.0) == "COMPLETE", "event must complete at duration")
	tornado.free()

func test_staged_collapse() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	var building := DestructibleBuilding.new()
	building.configure(Vector3(5.0, 4.0, 5.0), true)
	root.add_child(building)
	building.evaluate_collapse("PEAK", "Hard", 23.9)
	check(building.has_collapsed == false, "building must resist sub-threshold wind")
	building.evaluate_collapse("PEAK", "Normal", 30.0)
	check(building.has_collapsed == false, "Normal difficulty must not trigger full collapse")
	building.evaluate_collapse("PEAK", "Hard", 24.0)
	check(building.has_collapsed == true, "extreme Hard peak wind must trigger full collapse")
	check(building.chunks.size() <= 8, "collapse must remain bounded to staged chunks")
	for chunk in building.chunks:
		check(chunk.has_signal("impact_reported"), "detached chunks must report impacts")
	building.reset_building()
	check(building.has_collapsed == false, "new run must restore the designated building")
	building.collapse()
	check(building.has_collapsed == true, "designated building must collapse")
	check(building.chunks.size() > 0, "collapse must create staged chunks")
	check(building.chunks.size() <= 8, "collapse must remain bounded to staged chunks")
	for chunk in building.chunks:
		check(chunk.has_signal("impact_reported"), "detached chunks must report impacts")
	building.free()
	root.free()
