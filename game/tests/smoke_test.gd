extends SceneTree

const PlayerController := preload("res://scripts/player_controller.gd")
const TornadoController := preload("res://scripts/tornado_controller.gd")
const DestructibleBuilding := preload("res://scripts/destructible_building.gd")
const ObjectiveResource := preload("res://scripts/objective_resource.gd")
const ObjectiveSequence := preload("res://scripts/objective_sequence.gd")
const Interactable := preload("res://scripts/interactable.gd")
const MainScene := preload("res://scenes/main.gd")

var failures: Array[String] = []
var checks := 0

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	test_fall_damage()
	test_debris_damage()
	test_health_clamp_and_defeat()
	test_player_reset()
	test_mouse_look()
	test_durations_and_presets()
	test_phase_transitions()
	test_staged_collapse()
	await test_tornado_prop_physics()
	test_tornado_wind_physics()
	test_wind_difficulty_scaling()
	test_player_wind_shelter()
	test_objective_foundation()
	test_village_objectives()
	test_village_district_and_cursor()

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
	tornado.victory = true
	tornado.tornado_center = Vector3(30.0, 0.0, 20.0)
	tornado.configure("Easy")
	check(not tornado.victory, "new event must reset victory state")
	check(tornado.tornado_center == Vector3.ZERO, "new event must reset tornado center")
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

func test_tornado_prop_physics() -> void:
	var world := Node3D.new()
	get_root().add_child(world)

	var ground := StaticBody3D.new()
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(20.0, 0.2, 20.0)
	ground_shape.shape = ground_box
	ground_shape.position.y = -0.1
	ground.add_child(ground_shape)
	world.add_child(ground)

	var tornado := TornadoController.new()
	tornado.moving_radius = 0.0
	tornado.configure("Hard")
	tornado.elapsed = tornado.duration * 0.82
	world.add_child(tornado)

	var prop := RigidBody3D.new()
	prop.add_to_group("wind_props")
	var prop_shape := CollisionShape3D.new()
	var prop_box := BoxShape3D.new()
	prop_box.size = Vector3(0.8, 0.5, 0.8)
	prop_shape.shape = prop_box
	prop.add_child(prop_shape)
	prop.position = Vector3(3.0, 0.3, 2.0)
	world.add_child(prop)

	for _frame in range(20):
		await physics_frame

	check(prop.linear_velocity.y > 1.0, "peak Hard wind must lift a simulated loose prop")
	check(Vector2(prop.linear_velocity.x, prop.linear_velocity.z).length() > 1.0, "peak Hard wind must move a simulated loose prop laterally")
	world.free()

func test_tornado_wind_physics() -> void:
	var tornado := TornadoController.new()
	get_root().add_child(tornado)
	tornado.configure("Hard")
	tornado.tornado_center = Vector3.ZERO
	tornado.elapsed = tornado.duration * 0.82

	var strong_wind := tornado.get_wind_at(Vector3(3.0, 0.0, 2.0))
	check(strong_wind.y > 24.0, "peak Hard strong-wind lift must exceed gravity acceleration")
	check(Vector2(strong_wind.x, strong_wind.z).length() > 15.0, "peak Hard wind must provide visible lateral acceleration")
	check(strong_wind.length() <= 44.0, "tornado wind vector must remain bounded")

	check(tornado.get_wind_at(Vector3(13.0, 0.0, 0.0)) == Vector3.ZERO, "body at tornado radius edge must receive no wind")
	check(tornado.get_wind_at(Vector3(20.0, 0.0, 0.0)) == Vector3.ZERO, "body outside tornado field must receive no wind")
	tornado.stop()
	check(tornado.get_wind_at(Vector3(3.0, 0.0, 2.0)) == Vector3.ZERO, "inactive tornado must contribute no wind")
	tornado.free()

func test_wind_difficulty_scaling() -> void:
	var position := Vector3(3.0, 0.0, 2.0)
	var winds: Dictionary = {}
	for preset_name in ["Easy", "Normal", "Hard"]:
		var tornado := TornadoController.new()
		tornado.configure(preset_name)
		tornado.tornado_center = Vector3.ZERO
		tornado.elapsed = tornado.duration * 0.82
		winds[preset_name] = tornado.get_wind_at(position)
		tornado.free()
	check(winds["Normal"].length() > winds["Easy"].length(), "Normal peak wind must be stronger than Easy")
	check(winds["Hard"].length() > winds["Normal"].length(), "Hard peak wind must be stronger than Normal")
	check(winds["Hard"].y > winds["Normal"].y, "Hard peak wind must provide more lift than Normal")

func test_player_wind_shelter() -> void:
	var exposed := CharacterBody3D.new()
	exposed.set_script(PlayerController)
	exposed.set_shelter_exposure(1.0)

	var sheltered := CharacterBody3D.new()
	sheltered.set_script(PlayerController)
	sheltered.set_shelter_exposure(0.25)
	var wind := Vector3(20.0, 30.0, 10.0)
	var delta := 1.0 / 60.0
	for _frame in range(60):
		exposed.set_wind(wind, delta)
		sheltered.set_wind(wind, delta)
		exposed.integrate_wind_velocity(delta)
		sheltered.integrate_wind_velocity(delta)

	check(exposed.wind_velocity.length() > 0.2, "exposed player must retain meaningful horizontal wind velocity")
	check(exposed.wind_acceleration.is_equal_approx(sheltered.wind_acceleration * 4.0), "shelter must reduce horizontal wind acceleration to exactly 25 percent")
	check(exposed.wind_velocity.length() > sheltered.wind_velocity.length(), "shelter must reduce retained horizontal wind motion")
	check(exposed.velocity.y > sheltered.velocity.y, "exposed player must retain stronger lift than sheltered player")
	exposed.free()
	sheltered.free()

func test_objective_foundation() -> void:
	var first := ObjectiveResource.new()
	first.objective_id = "reach_shelter"
	first.objective_type = ObjectiveResource.ObjectiveType.REACH
	first.title = "Reach shelter"
	first.prompt = "Move to the reinforced shelter"
	first.target_id = "bunker"

	var second := ObjectiveResource.new()
	second.objective_id = "activate_radio"
	second.objective_type = ObjectiveResource.ObjectiveType.INTERACT
	second.title = "Activate radio"
	second.prompt = "Use the emergency radio"
	second.target_id = "radio"

	var sequence: ObjectiveSequence = ObjectiveSequence.new()
	get_root().add_child(sequence)
	sequence.configure([first, second])
	sequence.register_target("bunker")
	sequence.register_target("radio")
	sequence.set_run_active(true)
	sequence.start()
	check(sequence.get_active_objective().objective_id == "reach_shelter", "sequence must activate its first objective")
	var active_before_repeat := sequence.active_index
	sequence.start()
	check(sequence.active_index == active_before_repeat, "repeated start must not restart or duplicate the active objective")

	sequence.complete_objective("radio")
	check(sequence.get_active_objective().objective_id == "reach_shelter", "unknown objective completion must not advance the sequence")
	sequence.complete_objective("bunker")
	check(sequence.get_active_objective().objective_id == "activate_radio", "matching completion must advance to the next objective")
	sequence.complete_objective("radio")
	check(sequence.state == ObjectiveSequence.State.COMPLETED, "final matching completion must finish the sequence")

	sequence.reset_sequence()
	check(sequence.state == ObjectiveSequence.State.INACTIVE, "reset must clear active objective state")
	sequence.set_run_active(false)
	sequence.complete_objective("bunker")
	check(sequence.state == ObjectiveSequence.State.INACTIVE, "objective completion must be ignored after run end")

	var invalid_sequence: ObjectiveSequence = ObjectiveSequence.new()
	get_root().add_child(invalid_sequence)
	invalid_sequence.configure([first])
	invalid_sequence.set_run_active(true)
	invalid_sequence.start()
	check(invalid_sequence.state == ObjectiveSequence.State.BLOCKED, "missing required target must block the objective")
	invalid_sequence.set_run_active(false)
	invalid_sequence.free()

	var interactable: Interactable = Interactable.new()
	get_root().add_child(interactable)
	interactable.target_id = "radio"
	interactable.complete()
	check(interactable.completed, "interactable must record completion")
	interactable.complete()
	check(interactable.completed, "duplicate interactable completion must remain idempotent")
	interactable.reset_interaction()
	check(not interactable.completed, "new run must reset interactable completion")
	interactable.free()
	sequence.free()

func test_village_objectives() -> void:
	var main_scene: Node3D = MainScene.new()
	get_root().add_child(main_scene)
	await physics_frame

	var sequence: ObjectiveSequence = main_scene.objective_sequence
	check(sequence.objectives.size() == 4, "village run must contain four visible objectives")
	check(sequence.registered_targets.has("school"), "school/clinic objective target must be registered")
	check(sequence.registered_targets.has("bunker"), "bunker objective target must be registered")
	check(sequence.registered_targets.has("radio"), "radio objective target must be registered")
	check(sequence.registered_targets.has("evacuation"), "evacuation objective target must be registered")

	var radio_markers: Array = main_scene.get_tree().get_nodes_in_group("interactables")
	var radio_found := false
	var bunker_found := false
	for marker in radio_markers:
		if is_instance_valid(marker) and marker.target_id == "radio":
			radio_found = true
		if is_instance_valid(marker) and marker.target_id == "bunker":
			bunker_found = true
	check(radio_found, "village must contain a physical emergency radio marker")
	check(bunker_found, "village must contain a physical reinforced bunker marker")

	main_scene.running = true
	sequence.set_run_active(true)
	sequence.start()
	for marker in radio_markers:
		if is_instance_valid(marker) and marker.target_id == "bunker":
			check(not marker.interaction_enabled, "out-of-order bunker entry must be disabled")
			marker.complete()
			check(not marker.completed, "out-of-order bunker completion must remain incomplete")
	main_scene.free()

func test_village_district_and_cursor() -> void:
	var main_scene: Node3D = MainScene.new()
	get_root().add_child(main_scene)
	await physics_frame

	check(main_scene.buildings.size() >= 16, "district must contain a medium ring of buildings")
	check(main_scene.has_node("VillageSquare"), "district must contain a central village square")
	check(main_scene.has_node("VillageGround"), "district must contain a ground with physical collision")

	main_scene.running = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var left_click := InputEventMouseButton.new()
	left_click.button_index = MOUSE_BUTTON_LEFT
	left_click.pressed = true
	main_scene._unhandled_input(left_click)
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "left-click during an active run must restore FPS cursor capture")

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main_scene._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "window refocus during an active run must restore FPS cursor capture")

	main_scene.player.play_active = true
	main_scene.player.toggle_cursor_capture()
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Escape during an active run must release the FPS cursor")
	main_scene.player.toggle_cursor_capture()
	check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Escape again during an active run must recapture the FPS cursor")

	main_scene.running = false
	main_scene.player.play_active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var old_mode := Input.mouse_mode
	main_scene._unhandled_input(left_click)
	check(Input.mouse_mode == old_mode, "outcome/menu state must not recapture the cursor")
	main_scene.player.toggle_cursor_capture()
	check(Input.mouse_mode == old_mode, "Escape in outcome/menu state must not recapture the FPS cursor")

	var tornado: TornadoController = TornadoController.new()
	tornado.configure("Hard")
	tornado.tornado_center = Vector3.ZERO
	tornado.elapsed = tornado.duration * 0.82
	var district_covered := false
	for step in range(720):
		var angle := step * TAU / 720.0
		tornado.tornado_center = Vector3(cos(angle) * 112.75, 0.0, sin(angle) * 112.75)
		if tornado.get_wind_at(Vector3(0.0, 0.0, -112.0)).length() > 0.0:
			district_covered = true
			break
	check(district_covered, "tornado orbit must reach the southern evacuation objective")
	tornado.free()
	main_scene.free()
