extends SceneTree

const PlayerController := preload("res://scripts/player_controller.gd")
const TornadoController := preload("res://scripts/tornado_controller.gd")
const DestructibleBuilding := preload("res://scripts/destructible_building.gd")
const ObjectiveResource := preload("res://scripts/objective_resource.gd")
const ObjectiveSequence := preload("res://scripts/objective_sequence.gd")
const Interactable := preload("res://scripts/interactable.gd")
const MainScene := preload("res://scenes/main.gd")
const WindProp := preload("res://scripts/wind_prop.gd")
const TownDistrictGenerator := preload("res://scripts/town_district_generator.gd")
const TownBuilding := preload("res://scripts/town_building.gd")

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
	test_generated_layout_seed_range()
	await test_staged_collapse()
	await test_tornado_prop_physics()
	test_tornado_wind_physics()
	await test_urban_wind_cover_and_hidden_pursuit()
	test_wind_difficulty_scaling()
	test_player_wind_shelter()
	test_objective_foundation()
	await test_village_objectives()
	await test_village_district_and_cursor()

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
	check(tornado.duration == 300.0, "Easy duration must be 300 seconds")
	tornado.configure("Normal")
	check(tornado.duration == 300.0, "Normal duration must be 300 seconds")
	tornado.configure("Hard")
	check(tornado.duration == 300.0, "Hard duration must be 300 seconds")
	check(tornado.wind_multiplier == 1.35, "Hard wind multiplier must be 1.35")
	tornado.configure("Unknown")
	check(tornado.preset_name == "Normal", "unknown preset must fall back to Normal")
	check(tornado.duration == 300.0, "unknown preset fallback duration must be 300 seconds")
	tornado.victory = true
	tornado.tornado_center = Vector3(30.0, 0.0, 20.0)
	tornado.configure("Easy")
	check(not tornado.victory, "new event must reset victory state")
	check(tornado.tornado_center == Vector3.ZERO, "new event must reset tornado center")
	tornado.free()

func test_phase_transitions() -> void:
	var tornado := TornadoController.new()
	get_root().add_child(tornado)
	check(tornado.get_phase_at(0.0, 300.0) == "CALM", "five-minute run must begin in CALM")
	check(tornado.get_phase_at(59.99, 300.0) == "CALM", "calm must hold through 60 seconds")
	check(tornado.get_phase_at(60.0, 300.0) == "FORMING", "forming must begin at 60 seconds")
	check(tornado.get_phase_at(149.99, 300.0) == "FORMING", "forming must hold through 150 seconds")
	check(tornado.get_phase_at(150.0, 300.0) == "DANGEROUS", "dangerous must begin at 150 seconds")
	check(tornado.get_phase_at(239.99, 300.0) == "DANGEROUS", "dangerous must hold through 240 seconds")
	check(tornado.get_phase_at(240.0, 300.0) == "EXTREME", "extreme must begin at 240 seconds")
	check(tornado.get_phase_at(300.0, 300.0) == "COMPLETE", "event must complete at 300 seconds")
	var warned_directions: Array[Vector2] = []
	var shifted_directions: Array[Vector2] = []
	tornado.wind_shift_warning.connect(func(direction: Vector2) -> void: warned_directions.append(direction))
	tornado.wind_shifted.connect(func(direction: Vector2) -> void: shifted_directions.append(direction))
	tornado.configure("Normal")
	tornado.elapsed = 18.0
	tornado._process(0.016)
	check(warned_directions.size() == 1, "wind shift must be telegraphed before it occurs")
	tornado.elapsed = 23.0
	tornado._process(0.016)
	check(shifted_directions.size() == 1, "wind direction must shift after the warning")
	if warned_directions.size() == 1 and shifted_directions.size() == 1:
		check(warned_directions[0].is_equal_approx(shifted_directions[0]), "telegraphed direction must match the wind shift")
	tornado.free()

func test_generated_layout_seed_range() -> void:
	var generator := TownDistrictGenerator.new()
	get_root().add_child(generator)
	var exhausted := 0
	var failure_reasons: Dictionary = {}
	for seed in range(100):
		var valid := false
		var last_error := ""
		for retry in range(32):
			var candidate := generator.build_candidate(seed + retry)
			if generator.validate_layout(candidate):
				valid = true
				break
			last_error = candidate.get("error", "validation")
		if not valid:
			exhausted += 1
			failure_reasons[last_error] = failure_reasons.get(last_error, 0) + 1
	if exhausted > 0:
		print("GENERATION FAILURE REASONS: ", failure_reasons)
	check(exhausted == 0, "seeds 0–99 must not exhaust bounded layout retries")
	generator.free()

func test_staged_collapse() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	var building := DestructibleBuilding.new()
	building.configure(Vector3(5.0, 4.0, 5.0), true)
	root.add_child(building)
	building.evaluate_collapse("CALM", "Easy", 10.0, 1.0)
	check(building.has_collapsed == false, "calm wind must not immediately collapse a structure")
	var one_step_building := DestructibleBuilding.new()
	one_step_building.configure(Vector3(5.0, 4.0, 5.0))
	var many_step_building := DestructibleBuilding.new()
	many_step_building.configure(Vector3(5.0, 4.0, 5.0))
	one_step_building.evaluate_collapse("EXTREME", "Hard", 30.0, 0.5)
	for _frame in range(30):
		many_step_building.evaluate_collapse("EXTREME", "Hard", 30.0, 1.0 / 60.0)
	check(is_equal_approx(one_step_building.structural_damage, many_step_building.structural_damage), "structural damage must scale with elapsed time, not frame count")
	check(not many_step_building.has_collapsed, "sustained wind loading must not collapse structures in a few frames")
	one_step_building.free()
	many_step_building.free()
	building.add_structural_damage(100.0)
	check(building.has_collapsed == true, "accumulated structural damage must cause physical failure")
	check(building.chunks.size() <= 8, "collapse must remain bounded to staged chunks")
	for chunk in building.chunks:
		check(chunk.has_signal("impact_reported"), "detached chunks must report impacts")
		check(chunk is RigidBody3D, "detached debris must remain physics-driven")
		var has_collision_shape := false
		for child in chunk.get_children():
			if child is CollisionShape3D:
				has_collision_shape = true
		check(has_collision_shape, "detached debris must retain physical collision")
	var loose_prop := WindProp.new()
	get_root().add_child(loose_prop)
	loose_prop.global_position.y = -5.0
	loose_prop._physics_process(0.016)
	check(loose_prop.global_position.y == -5.0, "fallen debris must not be timer-reset to a new location")
	loose_prop.free()
	building.reset_building()
	check(building.has_collapsed == false, "new run must restore the designated building")
	building.collapse()
	check(building.has_collapsed == true, "designated building must collapse")
	check(building.chunks.size() > 0, "collapse must create staged chunks")
	check(building.chunks.size() <= 8, "collapse must remain bounded to staged chunks")
	for chunk in building.chunks:
		check(chunk.has_signal("impact_reported"), "detached chunks must report impacts")
	var town_building := TownBuilding.new()
	town_building.configure_archetype(Vector3(8.0, 0.0, 10.0), "Apartment", 1)
	root.add_child(town_building)
	town_building.collapse()
	await physics_frame
	check(town_building.get_node_or_null("StairRamp0") == null, "collapsed town buildings must remove their stair collision bodies")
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

func test_urban_wind_cover_and_hidden_pursuit() -> void:
	var world := Node3D.new()
	get_root().add_child(world)
	var building := DestructibleBuilding.new()
	building.position = Vector3(0.0, 0.0, 6.0)
	building.configure(Vector3(8.0, 8.0, 8.0))
	world.add_child(building)
	var player := CharacterBody3D.new()
	player.position = Vector3(0.0, 0.0, 10.0)
	world.add_child(player)
	var tornado := TornadoController.new()
	tornado.configure("Hard")
	tornado.player = player
	tornado.buildings = [building]
	tornado.wind_direction = Vector2(0.0, 1.0)
	tornado.last_known_player_position = Vector3(10.0, 0.0, 10.0)
	tornado.elapsed = tornado.duration * 0.9
	tornado.next_shift_time = tornado.duration
	world.add_child(tornado)
	await physics_frame

	var cover_position := Vector3(0.0, 0.0, 6.0)
	tornado.buildings.clear()
	var exposed_wind := tornado.get_wind_at(cover_position)
	tornado.buildings = [building]
	var sheltered_wind := tornado.get_wind_at(cover_position)
	check(tornado.get_upwind_cover_factor(cover_position) < 1.0, "upwind building must be detected as a wind shelter")
	check(Vector2(sheltered_wind.x, sheltered_wind.z).length() < Vector2(exposed_wind.x, exposed_wind.z).length(), "upwind building geometry must reduce local street-level wind")
	check(not tornado.can_track_player_directly(), "tornado must not track a player hidden behind a building")
	tornado._process(0.016)
	check(tornado.last_known_player_position == Vector3(10.0, 0.0, 10.0), "hidden-player pursuit must keep using the last visible position")
	world.free()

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
	for marker in main_scene.objective_interactables:
		if is_instance_valid(marker) and marker.target_id == "bunker":
			check(not marker.interaction_enabled, "out-of-order bunker entry must be disabled")
			marker.complete()
			check(not marker.completed, "out-of-order bunker completion must remain incomplete")
	main_scene.free()

func test_village_district_and_cursor() -> void:
	var main_scene: Node3D = MainScene.new()
	get_root().add_child(main_scene)
	await physics_frame

	check(main_scene.buildings.size() >= 96, "district must contain at least 96 dense district buildings")
	check(main_scene.get_node_or_null("TownDistrictGenerator/VillageSquare") != null, "district must contain a central village square")
	check(main_scene.get_node_or_null("TownDistrictGenerator/VillageGround") != null, "district must contain a ground with physical collision")

	var generator_a := TownDistrictGenerator.new()
	generator_a.position = Vector3(500.0, 0.0, 0.0)
	get_root().add_child(generator_a)
	var layout_a := generator_a.generate(12345)
	check(layout_a.get("valid", false), "a valid procedural candidate must activate")
	check(generator_a.validate_layout(layout_a), "a valid candidate must pass layout validation")
	check(generator_a.generated_buildings.size() >= 96, "generated district must contain at least 96 building placements")
	check(layout_a["landmark"] in ["Civic clock tower", "Market hall", "Old bell tower", "Modern civic building"], "generated district must choose a landmark from the approved pool")
	check(generator_a.has_node("SignatureLandmark"), "generated district must place its selected landmark")
	check(generator_a.get_children().filter(func(child: Node) -> bool: return child.name.begins_with("StreetSign")).size() >= 4, "generated district must expose readable street identity")
	check(layout_a["road_segments"].size() >= 8, "generated district must contain real road segments, not placeholder route metadata")
	check(layout_a["courtyard"]["size"].x >= 20.0 and layout_a["courtyard"]["size"].y >= 20.0, "generated district must include a playable courtyard footprint")
	check(generator_a.has_node("VillageSquare") and generator_a.has_node("PlayableCourtyard"), "courtyard geometry must be physically present in the district")
	var recomputed_crossing := generator_a.get_district_crossing_distance(layout_a["route_positions"], layout_a["route_graph"], layout_a["road_paths_by_edge"])
	check(is_equal_approx(layout_a["crossing_distance"], recomputed_crossing), "crossing metric must be derived from actual route geometry")
	check(is_equal_approx(layout_a["crossing_seconds"], ceil(recomputed_crossing / PlayerController.WALK_SPEED)), "crossing seconds must match the derived geometry")
	var actual_spawn_exits := generator_a.count_spawn_exits(layout_a["spawn"], layout_a["road_segments"])
	check(layout_a["spawn_exit_count"] == actual_spawn_exits and actual_spawn_exits >= 2, "spawn exits must be derived from roads meeting the spawn")
	var building_specs: Array = layout_a["building_specs"]
	check(building_specs.size() >= 96, "generated district must contain fixed and occupied building placements")
	check(layout_a["frontage_ratio"] >= 0.65, "dense districts must occupy at least 65 percent of eligible block frontage")
	check(generator_a.get_max_frontage_gap(building_specs) <= 2.5, "adjacent facades must not leave unmarked gaps wider than 2.5 meters")
	var has_narrow_road := false
	var has_avenue := false
	for road in layout_a["road_segments"]:
		if float(road["width"]) >= 5.0 and float(road["width"]) < 8.0:
			has_narrow_road = true
		if float(road["width"]) >= 12.0:
			has_avenue = true
	check(has_narrow_road, "district must contain narrow local streets")
	check(has_avenue, "district must retain occasional wider avenues")
	var geometry_overlap_free := true
	for spec_index in range(building_specs.size()):
		var spec: Dictionary = building_specs[spec_index]
		if generator_a.building_overlaps_courtyard(spec["position"], spec["size"], layout_a["courtyard"]):
			geometry_overlap_free = false
		if generator_a.building_overlaps_roads(spec["position"], spec["size"], layout_a["road_segments"]):
			geometry_overlap_free = false
		for prior_index in range(spec_index):
			var prior: Dictionary = building_specs[prior_index]
			if generator_a.aabb_overlap(spec["position"], spec["size"], prior["position"], prior["size"], 2.0):
				geometry_overlap_free = false
	check(geometry_overlap_free, "building placements must avoid roads, courtyard, and one another")
	for building in generator_a.generated_buildings:
		check(Vector2(building.global_position.x - layout_a["landmark_anchor"].x, building.global_position.z - layout_a["landmark_anchor"].z).length() > 14.0, "landmark must not overlap an occupied building")
	check(layout_a["crossing_seconds"] >= 60 and layout_a["crossing_seconds"] <= 90, "calm district crossing must take 60–90 seconds")
	check(is_equal_approx(layout_a["crossing_seconds"], ceil(layout_a["crossing_distance"] / PlayerController.WALK_SPEED)), "crossing time must match actual road length and player walking speed")
	check(layout_a["spawn"] != Vector3.ZERO, "generated spawn must be a defined safe location")
	check(abs(layout_a["spawn"].x) <= 20.0 and abs(layout_a["spawn"].z) <= 20.0, "spawn must be inside the open central plaza")
	check(layout_a["spawn_exit_count"] >= 2, "safe spawn must have at least two clear routes")
	check(generator_a.has_alternate_route(layout_a["route_graph"]), "district must retain a route if any one street edge is blocked")
	var enterable_count := 0
	var has_low := false
	var has_mid := false
	var has_tall := false
	var archetype_set: Dictionary = {}
	for building in generator_a.generated_buildings:
		if building is TownBuilding and building.storeys >= 2 and building.storeys <= 10 and building.stairs_connected:
			enterable_count += 1
		if building is TownBuilding:
			if building.storeys <= 3:
				has_low = true
			elif building.storeys <= 6:
				has_mid = true
			else:
				has_tall = true
			archetype_set[building.archetype] = true
	check(enterable_count > generator_a.generated_buildings.size() * 3 / 4, "a majority of occupied buildings must be enterable")
	check(has_low and has_mid and has_tall, "district must include low, mid, and tall storey bands")
	check(archetype_set.size() >= 4, "district must include at least four architectural archetypes")
	await physics_frame
	var test_building := generator_a.generated_buildings[0] as TownBuilding
	for floor_index in range(test_building.storeys):
		check(test_building.get_node_or_null("StairRamp%d" % floor_index) != null, "each occupied floor must connect through a physical stair ramp")
	check(test_building.find_children("*Glass", "MeshInstance3D", true, false).size() >= test_building.storeys * 4, "occupied building floors must have arcade-style facade windows")
	var doorway_start := test_building.global_position + Vector3(0.0, 2.4, test_building.house_size.z * 0.5 + 2.0)
	var doorway_end := test_building.global_position + Vector3(0.0, 2.4, 0.0)
	var doorway_query := PhysicsRayQueryParameters3D.create(doorway_start, doorway_end)
	var doorway_hit := get_root().get_world_3d().direct_space_state.intersect_ray(doorway_query)
	check(doorway_hit.is_empty(), "generated building entrance must have a clear physical doorway")
	var layout_b := generator_a.generate(98765)
	check(layout_b.get("valid", false), "restart generation must produce a valid candidate")
	check(layout_b["signature"] != layout_a["signature"], "separate runs must use different layouts")
	check(layout_b["street_bend"] != layout_a["street_bend"], "street network geometry must vary between generated runs")
	check(layout_b["building_order"] != layout_a["building_order"], "building placement order must vary between generated runs")
	check(layout_b["road_segments"][0]["a"] != layout_a["road_segments"][0]["a"], "road junction geometry must vary between runs")
	check(layout_b["courtyard"]["center"] != layout_a["courtyard"]["center"] or layout_b["courtyard"]["size"] != layout_a["courtyard"]["size"], "courtyard geometry must vary between runs")
	var invalid_layout := {"valid": true, "route_count": 1, "spawn_exit_count": 1, "courtyard_count": 1, "loop_count": 1, "route_graph": {"north_west": ["north_east"], "north_east": ["north_west"]}, "spawn": Vector3.ZERO, "crossing_seconds": 75.0}
	check(not generator_a.validate_layout(invalid_layout), "candidate with insufficient alternate routes must be rejected")
	var mismatched_geometry := layout_b.duplicate(true)
	mismatched_geometry["crossing_seconds"] = 999.0
	check(not generator_a.validate_layout(mismatched_geometry), "candidate with placeholder or mismatched crossing metrics must be rejected")
	var no_courtyard := layout_b.duplicate(true)
	no_courtyard["courtyard"] = {}
	check(not generator_a.validate_layout(no_courtyard), "candidate without a real courtyard footprint must be rejected")
	check(layout_b["route_count"] >= 2 and layout_b["loop_count"] >= 1, "activated districts must retain alternate loops")
	var retry_generator := TownDistrictGenerator.new()
	get_root().add_child(retry_generator)
	for seed_value in [111, 112, 113, 615, 616, 617, 618, 692, 693, 694, 729]:
		var retry_layout := retry_generator.generate(seed_value)
		check(retry_layout.get("valid", false), "bounded district generation must recover for seed %d" % seed_value)
		if retry_layout.get("valid", false):
			check(retry_layout["spawn_exit_count"] == retry_generator.count_spawn_exits(retry_layout["spawn"], retry_layout["road_segments"]), "seed %d exits must match the generated spawn geometry" % seed_value)
	retry_generator.free()
	generator_a.free()
	var initial_signature: String = main_scene.district_layout["signature"]
	main_scene.start_event("Easy")
	check(main_scene.district_layout["signature"] != initial_signature, "starting a new event must generate a fresh district")
	check(main_scene.running, "event must start only after a valid district is generated")
	check(main_scene.tornado.phase_name == "CALM", "start_event must display the configured CALM opening phase")
	check(main_scene.phase_label.text.contains("CALM"), "HUD phase label must match the configured opening phase")
	for marker in main_scene.objective_interactables:
		var target_position: Vector3 = main_scene.district_layout["key_positions"][marker.target_id]
		check(marker.position == target_position, "objective marker must relocate to its regenerated key position")
	main_scene._on_wind_shift_warning(Vector2.RIGHT)
	check(main_scene.wind_warning_label.text.contains("E"), "wind shift warning must be visible and directional")
	main_scene._on_wind_shifted(Vector2.DOWN)
	check(main_scene.wind_warning_label.text.contains("S"), "wind shift confirmation must show the direction that took effect")

	main_scene.running = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var left_click := InputEventMouseButton.new()
	left_click.button_index = MOUSE_BUTTON_LEFT
	left_click.pressed = true
	main_scene._unhandled_input(left_click)
	if DisplayServer.get_name() != "headless":
		check(Input.mouse_mode == Input.MOUSE_MODE_CONFINED_HIDDEN, "left-click during an active run must hide and confine the FPS cursor")

		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		main_scene._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		check(Input.mouse_mode == Input.MOUSE_MODE_CONFINED_HIDDEN, "window refocus during an active run must hide and confine the FPS cursor")

		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		main_scene._notification(Node.NOTIFICATION_WM_MOUSE_ENTER)
		check(Input.mouse_mode == Input.MOUSE_MODE_CONFINED_HIDDEN, "mouse re-entry during an active run must hide and confine the FPS cursor")

		main_scene.player.play_active = true
		main_scene.player.capture_cursor()
		check(Input.mouse_mode == Input.MOUSE_MODE_CONFINED_HIDDEN, "Escape during an active run must not release the FPS cursor")

		main_scene.running = false
		main_scene.player.play_active = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var old_mode := Input.mouse_mode
		main_scene._unhandled_input(left_click)
		check(Input.mouse_mode == old_mode, "outcome/menu state must not recapture the cursor")
		main_scene.player.capture_cursor()
		check(Input.mouse_mode == old_mode, "Escape in outcome/menu state must not recapture the FPS cursor")
	else:
		check(main_scene.running and main_scene.player.play_active, "cursor capture requires an active graphical window")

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
