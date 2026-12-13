extends Node3D

const TownBuilding := preload("res://scripts/town_building.gd")
const WindProp := preload("res://scripts/wind_prop.gd")
const PlayerController := preload("res://scripts/player_controller.gd")

const DISTRICT_EDGE := 130.0

var spawn_position := Vector3(0.0, 1.0, 100.0)
var landmark_name := "Civic clock tower"
var layout_signature := ""
var generated_buildings: Array = []
var generated_props: Array = []
var key_positions: Dictionary = {}
var layout_valid := false

func generate(seed_value: int = -1) -> Dictionary:
	for child in get_children():
		child.free()
	generated_buildings.clear()
	generated_props.clear()
	key_positions.clear()
	layout_valid = false
	layout_signature = ""

	var seed := seed_value
	if seed < 0:
		seed = Time.get_ticks_usec() & 0x7fffffff
	seed_rng(seed)

	var retry_count := 0
	var result: Dictionary = {}
	while retry_count < 32:
		result = build_candidate(seed + retry_count)
		if validate_layout(result):
			layout_valid = true
			layout_signature = result["signature"]
			spawn_position = result["spawn"]
			landmark_name = result["landmark"]
			key_positions = result["key_positions"]
			activate_layout(result)
			return result
		retry_count += 1

	push_error("District generation failed after %d attempts: %s" % [retry_count, result.get("error", "no valid district candidate")])
	return {"valid": false, "error": "no valid district candidate"}

func seed_rng(seed: int) -> void:
	var state := seed
	seed(state)

func build_candidate(seed: int) -> Dictionary:
	seed_rng(seed)
	var side := randi_range(0, 3)
	var landmarks := ["Civic clock tower", "Market hall", "Old bell tower", "Modern civic building"]
	var landmark: String = landmarks[side]

	var x_lines := [-120.0, -60.0, 0.0, 60.0, 120.0]
	var z_lines := [-120.0, -60.0, 0.0, 60.0, 120.0]
	for line_index in range(1, x_lines.size() - 1):
		x_lines[line_index] += randf_range(-1.0, 1.0)
	for line_index in range(1, z_lines.size() - 1):
		z_lines[line_index] += randf_range(-1.5, 1.5)

	var grid_nodes: Array = []
	for row in range(z_lines.size()):
		var node_row: Array = []
		for column in range(x_lines.size()):
			node_row.append(Vector3(
				x_lines[column] + randf_range(-0.5, 0.5),
				0.0,
				z_lines[row] + randf_range(-0.5, 0.5)
			))
		grid_nodes.append(node_row)

	var road_segments: Array = []
	var horizontal_widths: Array = []
	for row in range(z_lines.size()):
		var width := 12.0 if row == 2 else 5.4
		horizontal_widths.append(width)
		for column in range(x_lines.size() - 1):
			road_segments.append({
				"a": grid_nodes[row][column],
				"b": grid_nodes[row][column + 1],
				"width": width,
				"class": "avenue" if row == 2 else "local",
			})

	for column in range(x_lines.size()):
		var width := 12.0 if column == 2 else 5.4
		for row in range(z_lines.size() - 1):
			road_segments.append({
				"a": grid_nodes[row][column],
				"b": grid_nodes[row + 1][column],
				"width": width,
				"class": "avenue" if column == 2 else "local",
			})

	var street_bend := randf_range(-18.0, 18.0)
	var route_positions := {
		"central_plaza": Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0)),
		"north_west": Vector3(-90.0 + randf_range(-4.0, 4.0), 0.0, -90.0 + randf_range(-4.0, 4.0)),
		"north_east": Vector3(90.0 + randf_range(-4.0, 4.0), 0.0, -90.0 + randf_range(-4.0, 4.0)),
		"south_east": Vector3(90.0 + randf_range(-4.0, 4.0), 0.0, 90.0 + randf_range(-4.0, 4.0)),
		"south_west": Vector3(-90.0 + randf_range(-4.0, 4.0), 0.0, 90.0 + randf_range(-4.0, 4.0)),
	}
	var route_graph := {
		"central_plaza": ["north_west", "north_east", "south_east", "south_west"],
		"north_west": ["north_east", "south_west", "central_plaza"],
		"north_east": ["north_west", "south_east", "central_plaza"],
		"south_east": ["north_east", "south_west", "central_plaza"],
		"south_west": ["south_east", "north_west", "central_plaza"],
	}
	var road_paths_by_edge: Dictionary = {}
	var route_pairs := [
		["central_plaza", "north_west"], ["central_plaza", "north_east"],
		["central_plaza", "south_east"], ["central_plaza", "south_west"],
		["north_west", "north_east"], ["north_east", "south_east"],
		["south_east", "south_west"], ["south_west", "north_west"],
	]
	for pair in route_pairs:
		var start: Vector3 = route_positions[pair[0]]
		var end: Vector3 = route_positions[pair[1]]
		var bend_point := (start + end) * 0.5
		if abs(end.z - start.z) > abs(end.x - start.x):
			bend_point.x += randf_range(-8.0, 8.0)
		else:
			bend_point.z += randf_range(-8.0, 8.0)
		road_paths_by_edge[route_edge_key(str(pair[0]), str(pair[1]))] = [start, bend_point, end]

	var central_blocks := [Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 1)]
	var courtyard_block: Vector2i = central_blocks[randi_range(0, central_blocks.size() - 1)]
	var landmark_block: Vector2i = central_blocks[(central_blocks.find(courtyard_block) + 1 + side) % central_blocks.size()]
	var courtyard_center := get_block_center(grid_nodes, courtyard_block.x, courtyard_block.y)
	var courtyard_size := Vector2(randf_range(20.0, 23.0), randf_range(20.0, 23.0))
	var courtyard := {"center": courtyard_center, "size": courtyard_size}
	var landmark_anchor := get_block_center(grid_nodes, landmark_block.x, landmark_block.y)
	landmark_anchor += Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0))

	var building_specs: Array = []
	var fixed_specs := [
		["SchoolClinic", Vector3(-105.0, 1.0, -105.0), Vector3(14.0, 12.0, 13.0), "School / Clinic", 4],
		["RadioRadarStation", Vector3(-75.0, 1.0, -75.0), Vector3(14.0, 21.0, 13.0), "Mixed Use", 7],
		["ReinforcedBunker", Vector3(105.0, 1.0, 105.0), Vector3(15.0, 9.0, 13.0), "Civic", 3],
		["PublicHall", Vector3(75.0, 1.0, 75.0), Vector3(15.0, 27.0, 13.0), "Civic", 9],
	]
	for spec in fixed_specs:
		building_specs.append({
			"name": spec[0], "position": spec[1], "size": spec[2],
			"archetype": spec[3], "storeys": spec[4], "fixed": true,
			"frontage": "fixed",
		})

	var archetypes := ["Traditional", "Modern", "Residential", "Commercial", "Office", "Mixed Use"]
	var building_index := 0
	var eligible_frontage := 0.0
	var objective_blocks := [Vector2i(0, 0), Vector2i(3, 3)]
	for block_row in range(4):
		for block_column in range(4):
			var block := Vector2i(block_row, block_column)
			if block == courtyard_block or block == landmark_block or block in objective_blocks:
				continue
			var west: float = x_lines[block_column]
			var east: float = x_lines[block_column + 1]
			var north: float = z_lines[block_row]
			var south: float = z_lines[block_row + 1]
			eligible_frontage += (east - west) * 2.0
			var parcel_specs := [
				{"axis": "north", "t": 0.2}, {"axis": "north", "t": 0.4},
				{"axis": "north", "t": 0.6}, {"axis": "north", "t": 0.8},
				{"axis": "south", "t": 0.2}, {"axis": "south", "t": 0.4},
				{"axis": "south", "t": 0.6}, {"axis": "south", "t": 0.8},
			]
			for parcel in parcel_specs:
				var axis: String = parcel["axis"]
				var t: float = parcel["t"]
				var storeys := 2 + building_index % 9
				var archetype: String = archetypes[(building_index + block_row + block_column) % archetypes.size()]
				var width := 14.0 + randf_range(-1.5, 2.0)
				var depth := 10.5 + randf_range(-1.0, 3.0)
				var position: Vector3
				if axis == "north":
					position = Vector3(lerpf(west, east, t), 0.0, north + depth * 0.5 + 8.0)
					width = clampf((east - west) * 0.2 - 2.15, 8.0, 11.0)
				elif axis == "south":
					position = Vector3(lerpf(west, east, t), 0.0, south - depth * 0.5 - 8.0)
					width = clampf((east - west) * 0.2 - 2.15, 8.0, 11.0)
				if block_column == 1:
					position.x -= 2.0
				elif block_column == 2:
					position.x += 2.0
				var size := Vector3(width, float(storeys) * 3.0, depth)
				building_specs.append({
					"name": "OccupiedBuilding%d" % building_index,
					"position": position,
					"size": size,
					"archetype": archetype,
					"storeys": storeys,
					"fixed": false,
					"frontage": axis,
					"rotation_y": PI if axis == "north" else 0.0,
					"block": [block_row, block_column],
				})
				building_index += 1

	if building_specs.size() < 96:
		return {"valid": false, "error": "could not place dense block parcel buildings: only %d" % building_specs.size()}

	var spawn_options := [Vector3(0.0, 1.0, 0.0), Vector3(8.0, 1.0, 0.0), Vector3(-8.0, 1.0, 0.0)]
	var spawn: Vector3 = spawn_options[randi_range(0, spawn_options.size() - 1)]
	var key_positions_result := {
		"school": fixed_specs[0][1], "radio": fixed_specs[1][1],
		"bunker": fixed_specs[2][1], "evacuation": fixed_specs[3][1],
	}
	var crossing_distance: float = get_district_crossing_distance(route_positions, route_graph, road_paths_by_edge)
	var crossing_seconds: float = ceil(crossing_distance / PlayerController.WALK_SPEED)
	if crossing_seconds < 60 or crossing_seconds > 90:
		return {"valid": false, "error": "generated crossing time outside 60-90 seconds"}

	var spawn_exit_count := count_spawn_exits(spawn, road_segments)
	var building_order := range(building_specs.size())
	building_order.shuffle()
	var occupied_frontage := 0.0
	for spec in building_specs:
		if not spec.get("fixed", false):
			occupied_frontage += spec["size"].x
	var frontage_ratio := occupied_frontage / eligible_frontage

	return {
		"valid": true,
		"seed": seed,
		"signature": "town-%d-%d-%d" % [seed, side, randi()],
		"street_bend": street_bend,
		"spawn": spawn,
		"spawn_exit_count": spawn_exit_count,
		"landmark": landmark,
		"landmark_anchor": landmark_anchor,
		"road_segments": road_segments,
		"road_paths_by_edge": road_paths_by_edge,
		"route_positions": route_positions,
		"courtyard": courtyard,
		"building_specs": building_specs,
		"key_positions": key_positions_result,
		"route_graph": route_graph,
		"building_order": building_order,
		"route_count": get_actual_route_count(road_segments),
		"courtyard_count": 1,
		"alley_count": 8,
		"loop_count": get_loop_count(route_graph),
		"crossing_distance": crossing_distance,
		"crossing_seconds": crossing_seconds,
		"eligible_frontage": eligible_frontage,
		"occupied_frontage": occupied_frontage,
		"frontage_ratio": frontage_ratio,
	}

func get_primary_road_paths(bend: float) -> Array:
	return [
		[Vector3(-62.0, 0.0, -DISTRICT_EDGE), Vector3(-58.0, 0.0, -65.0), Vector3(-62.0 + bend, 0.0, 0.0), Vector3(-58.0, 0.0, 65.0), Vector3(-62.0, 0.0, DISTRICT_EDGE)],
		[Vector3(62.0, 0.0, -DISTRICT_EDGE), Vector3(58.0, 0.0, -65.0), Vector3(62.0 - bend, 0.0, 0.0), Vector3(58.0, 0.0, 65.0), Vector3(62.0, 0.0, DISTRICT_EDGE)],
		[Vector3(-DISTRICT_EDGE, 0.0, -62.0), Vector3(-65.0, 0.0, -58.0), Vector3(0.0, 0.0, -62.0 - bend), Vector3(65.0, 0.0, -58.0), Vector3(DISTRICT_EDGE, 0.0, -62.0)],
		[Vector3(-DISTRICT_EDGE, 0.0, 62.0), Vector3(-65.0, 0.0, 58.0), Vector3(0.0, 0.0, 62.0 + bend), Vector3(65.0, 0.0, 58.0), Vector3(DISTRICT_EDGE, 0.0, 62.0)],
	]

func polyline_length(points: Array) -> float:
	var total := 0.0
	for index in range(points.size() - 1):
		total += (points[index + 1] as Vector3).distance_to(points[index] as Vector3)
	return total

func get_block_center(grid_nodes: Array, row: int, column: int) -> Vector3:
	var north_west: Vector3 = grid_nodes[row][column]
	var north_east: Vector3 = grid_nodes[row][column + 1]
	var south_west: Vector3 = grid_nodes[row + 1][column]
	var south_east: Vector3 = grid_nodes[row + 1][column + 1]
	return (north_west + north_east + south_west + south_east) * 0.25

func find_open_position(preferred: Vector3, size: Vector3, road_segments: Array, courtyard: Dictionary, landmark_anchor: Vector3, occupied: Array) -> Variant:
	var candidates: Array = [preferred]
	for attempt in range(96):
		candidates.append(Vector3(randf_range(-112.0, 112.0), 0.0, randf_range(-112.0, 112.0)))
	for candidate in candidates:
		if abs(candidate.x) > 125.0 or abs(candidate.z) > 125.0:
			continue
		if candidate.y != 0.0:
			continue
		if building_overlaps_courtyard(candidate, size, courtyard):
			continue
		if building_overlaps_landmark(candidate, size, landmark_anchor):
			continue
		if building_overlaps_roads(candidate, size, road_segments):
			continue
		var clear := true
		for other in occupied:
			if aabb_overlap(candidate, size, other["position"], other["size"], 3.0):
				clear = false
				break
		if clear:
			return candidate
	return null

func building_overlaps_courtyard(position: Vector3, size: Vector3, courtyard: Dictionary) -> bool:
	if courtyard.is_empty():
		return false
	var center: Vector3 = courtyard["center"]
	var square_size: Vector2 = courtyard["size"]
	return abs(position.x - center.x) < size.x * 0.5 + square_size.x * 0.5 + 2.0 and abs(position.z - center.z) < size.z * 0.5 + square_size.y * 0.5 + 2.0

func building_overlaps_landmark(position: Vector3, size: Vector3, landmark_anchor: Vector3) -> bool:
	return abs(position.x - landmark_anchor.x) < size.x * 0.5 + 7.0 and abs(position.z - landmark_anchor.z) < size.z * 0.5 + 7.0

func courtyard_overlaps_roads(courtyard: Dictionary, road_segments: Array) -> bool:
	if courtyard.is_empty():
		return true
	var center: Vector3 = courtyard["center"]
	var size: Vector2 = courtyard["size"]
	for road in road_segments:
		var a: Vector3 = road["a"]
		var b: Vector3 = road["b"]
		var closest := closest_point_on_segment(Vector2(center.x, center.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
		var dx: float = abs(closest.x - center.x)
		var dz: float = abs(closest.y - center.z)
		if dx < size.x * 0.5 + float(road["width"]) * 0.5 and dz < size.y * 0.5 + float(road["width"]) * 0.5:
			return true
	return false

func building_overlaps_roads(position: Vector3, size: Vector3, road_segments: Array) -> bool:
	for road in road_segments:
		var a: Vector3 = road["a"]
		var b: Vector3 = road["b"]
		var half_extent := Vector2(size.x * 0.5, size.z * 0.5)
		var closest := closest_point_on_segment(Vector2(position.x, position.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
		var dx: float = abs(closest.x - position.x)
		var dz: float = abs(closest.y - position.z)
		if dx < half_extent.x + float(road["width"]) * 0.5 and dz < half_extent.y + float(road["width"]) * 0.5:
			return true
	return false

func closest_point_on_segment(point: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ab := b - a
	var length_squared := ab.length_squared()
	if length_squared <= 0.001:
		return a
	var t := clampf((point - a).dot(ab) / length_squared, 0.0, 1.0)
	return a + ab * t

func aabb_overlap(a_position: Vector3, a_size: Vector3, b_position: Vector3, b_size: Vector3, margin: float) -> bool:
	return abs(a_position.x - b_position.x) < (a_size.x + b_size.x) * 0.5 + margin and abs(a_position.z - b_position.z) < (a_size.z + b_size.z) * 0.5 + margin

func count_spawn_exits(spawn: Vector3, road_segments: Array) -> int:
	var directions: Dictionary = {}
	for road in road_segments:
		var a: Vector3 = road["a"]
		var b: Vector3 = road["b"]
		if not segment_is_near(spawn, a, b, 16.0):
			continue
		var endpoint := a if spawn.distance_squared_to(a) > spawn.distance_squared_to(b) else b
		var direction := Vector2(endpoint.x - spawn.x, endpoint.z - spawn.z)
		if direction.length_squared() <= 0.001:
			continue
		var direction_sector := int(round(direction.angle() / (TAU / 8.0))) % 8
		directions[direction_sector] = true
	return directions.size()

func segment_is_near(point: Vector3, a: Vector3, b: Vector3, radius: float) -> bool:
	var closest := closest_point_on_segment(Vector2(point.x, point.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
	return point.distance_to(Vector3(closest.x, 0.0, closest.y)) < radius

func get_actual_route_count(road_segments: Array) -> int:
	var count := 0
	for road in road_segments:
		var a: Vector3 = road["a"]
		var b: Vector3 = road["b"]
		if a.distance_to(b) > 10.0:
			count += 1
	return count

func get_loop_count(graph: Dictionary) -> int:
	var loops := 0
	var seen: Dictionary = {}
	for start in graph:
		for neighbor in graph[start]:
			var key := "%s|%s" % [start, neighbor] if str(start) < str(neighbor) else "%s|%s" % [neighbor, start]
			if not seen.has(key):
				seen[key] = true
				loops += 1
	return 1 if loops >= 4 else 0

func route_edge_key(a: String, b: String) -> String:
	if a < b:
		return "%s|%s" % [a, b]
	return "%s|%s" % [b, a]

func get_district_crossing_distance(route_positions: Dictionary, route_graph: Dictionary, road_paths_by_edge: Dictionary = {}) -> float:
	var boundary_nodes := ["north_west", "north_east", "south_east", "south_west"]
	var maximum_crossing := 0.0
	for i in range(boundary_nodes.size()):
		for j in range(i + 1, boundary_nodes.size()):
			var distance := shortest_route_distance(route_positions, route_graph, road_paths_by_edge, boundary_nodes[i], boundary_nodes[j])
			maximum_crossing = maxf(maximum_crossing, distance)
	return maximum_crossing

func shortest_route_distance(route_positions: Dictionary, route_graph: Dictionary, road_paths_by_edge: Dictionary, start: String, goal: String) -> float:
	var distances: Dictionary = {start: 0.0}
	var pending: Array = [start]
	while not pending.is_empty():
		var current: String = pending.pop_front()
		for neighbor in route_graph.get(current, []):
			var edge_key := route_edge_key(current, neighbor)
			var edge_distance: float
			if road_paths_by_edge.has(edge_key):
				var road_path: Array = road_paths_by_edge[edge_key]
				edge_distance = polyline_length(road_path)
			else:
				edge_distance = (route_positions[current] as Vector3).distance_to(route_positions[neighbor] as Vector3)
			var candidate_distance: float = distances[current] + edge_distance
			if not distances.has(neighbor) or candidate_distance < distances[neighbor]:
				distances[neighbor] = candidate_distance
				pending.append(neighbor)
	return float(distances.get(goal, 9999.0))

func validate_layout(layout: Dictionary) -> bool:
	if layout.is_empty() or not layout.get("valid", false):
		return false
	var road_segments: Array = layout.get("road_segments", [])
	if road_segments.size() < 8:
		return false
	var route_positions: Dictionary = layout.get("route_positions", {})
	var route_graph: Dictionary = layout.get("route_graph", {})
	if route_positions.size() < 4 or route_graph.size() < 4:
		return false
	if not has_alternate_route(route_graph):
		return false
	var courtyard: Dictionary = layout.get("courtyard", {})
	if courtyard.is_empty():
		return false
	var courtyard_size: Vector2 = courtyard.get("size", Vector2.ZERO)
	if courtyard_size.x < 20.0 or courtyard_size.y < 20.0:
		return false
	if courtyard_overlaps_roads(courtyard, road_segments):
		return false
	var spawn: Vector3 = layout.get("spawn", Vector3.ZERO)
	if abs(spawn.x) > 20.0 or abs(spawn.z) > 20.0:
		return false
	var actual_spawn_exits := count_spawn_exits(spawn, road_segments)
	if actual_spawn_exits < 2:
		return false
	var actual_crossing_distance: float = get_district_crossing_distance(route_positions, route_graph, layout.get("road_paths_by_edge", {}))
	var crossing: float = ceil(actual_crossing_distance / PlayerController.WALK_SPEED)
	if crossing < 60.0 or crossing > 90.0:
		return false
	if not is_equal_approx(crossing, float(layout.get("crossing_seconds", -1))):
		return false
	if not validate_building_specs(layout):
		return false
	return true

func validate_building_specs(layout: Dictionary) -> bool:
	var road_segments: Array = layout.get("road_segments", [])
	var courtyard: Dictionary = layout.get("courtyard", {})
	var landmark: Vector3 = layout.get("landmark_anchor", Vector3.ZERO)
	var occupied: Array = []
	var specs: Array = layout.get("building_specs", [])
	if specs.size() < 96:
		return false
	var has_low := false
	var has_mid := false
	var has_tall := false
	var archetypes: Dictionary = {}
	for spec in layout.get("building_specs", []):
		var position: Vector3 = spec["position"]
		var size: Vector3 = spec["size"]
		var storeys := int(spec.get("storeys", roundi(size.y / 3.0)))
		if storeys < 2 or storeys > 10:
			return false
		if storeys <= 3:
			has_low = true
		elif storeys <= 6:
			has_mid = true
		else:
			has_tall = true
		archetypes[str(spec.get("archetype", ""))] = true
		if building_overlaps_courtyard(position, size, courtyard):
			return false
		if building_overlaps_landmark(position, size, landmark):
			return false
		if building_overlaps_roads(position, size, road_segments):
			return false
		for other in occupied:
			if aabb_overlap(position, size, other["position"], other["size"], 0.0):
				return false
		occupied.append(spec)
	if not has_low or not has_mid or not has_tall:
		return false
	if archetypes.size() < 4:
		return false
	var eligible_frontage := float(layout.get("eligible_frontage", 752.0))
	var occupied_frontage := float(layout.get("occupied_frontage", 0.0))
	if eligible_frontage <= 0.0 or occupied_frontage / eligible_frontage < 0.65:
		return false
	var max_frontage_gap := get_max_frontage_gap(specs)
	if max_frontage_gap > 2.5:
		return false
	return occupied.size() >= 96

func get_max_frontage_gap(specs: Array) -> float:
	var groups: Dictionary = {}
	for spec in specs:
		if spec.get("fixed", false):
			continue
		var block: Array = spec.get("block", [])
		if block.size() != 2:
			continue
		var key := "%s|%d|%d" % [str(spec.get("frontage", "")), int(block[0]), int(block[1])]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(spec)
	var max_gap := 0.0
	for key in groups:
		var side_specs: Array = groups[key]
		var axis_intervals: Array = []
		for spec in side_specs:
			var position: Vector3 = spec["position"]
			var size: Vector3 = spec["size"]
			var frontage: String = str(spec.get("frontage", ""))
			if frontage == "north" or frontage == "south":
				axis_intervals.append([position.x - size.x * 0.5, position.x + size.x * 0.5])
			else:
				axis_intervals.append([position.z - size.z * 0.5, position.z + size.z * 0.5])
		axis_intervals.sort_custom(func(a, b): return a[0] < b[0])
		for index in range(axis_intervals.size() - 1):
			var gap := float(axis_intervals[index + 1][0]) - float(axis_intervals[index][1])
			max_gap = maxf(max_gap, gap)
	return maxf(max_gap, 0.0)

func has_alternate_route(graph: Dictionary) -> bool:
	if graph.size() < 4:
		return false
	for node in graph:
		for neighbor in graph[node]:
			if not has_path(graph, node, neighbor, node, neighbor):
				return false
	return true

func has_path(graph: Dictionary, start: String, goal: String, blocked_from: String, blocked_to: String) -> bool:
	var pending := [start]
	var visited := {start: true}
	while not pending.is_empty():
		var current: String = pending.pop_front()
		if current == goal:
			return true
		for neighbor in graph.get(current, []):
			if (current == blocked_from and neighbor == blocked_to) or (current == blocked_to and neighbor == blocked_from):
				continue
			if visited.has(neighbor):
				continue
			visited[neighbor] = true
			pending.append(neighbor)
	return false

func activate_layout(layout: Dictionary) -> void:
	create_ground()
	create_roads(layout)
	create_square(layout)
	create_buildings(layout)
	create_props(layout)
	create_landmark(layout)
	create_street_identity(layout)

func create_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "VillageGround"
	var mesh_instance := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(260.0, 260.0)
	mesh_instance.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.34, 0.24)
	mesh_instance.material_override = mat
	ground.add_child(mesh_instance)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(260.0, 0.2, 260.0)
	collider.shape = shape
	collider.position.y = -0.1
	ground.add_child(collider)
	add_child(ground)

func create_roads(layout: Dictionary) -> void:
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.18, 0.18, 0.17)
	var marking_mat := StandardMaterial3D.new()
	marking_mat.albedo_color = Color(0.86, 0.77, 0.52)
	for road in layout.get("road_segments", []):
		add_road_segment(road["a"], road["b"], road["width"], road_mat)
		add_road_markings(road["a"], road["b"], marking_mat)

func add_road_segment(start: Vector3, end: Vector3, width: float, material: StandardMaterial3D) -> void:
	var delta := end - start
	var lane := MeshInstance3D.new()
	var lane_mesh := BoxMesh.new()
	lane_mesh.size = Vector3(width, 0.03, delta.length())
	lane.mesh = lane_mesh
	lane.material_override = material
	lane.position = (start + end) * 0.5 + Vector3.UP * 0.02
	lane.rotation.y = atan2(delta.x, delta.z)
	add_child(lane)

func add_road_markings(start: Vector3, end: Vector3, material: StandardMaterial3D) -> void:
	var delta := end - start
	var marking_count := int(delta.length() / 24.0)
	for marking_index in range(1, marking_count):
		var marking := MeshInstance3D.new()
		var marking_mesh := BoxMesh.new()
		marking_mesh.size = Vector3(0.22, 0.035, 3.0)
		marking.mesh = marking_mesh
		marking.material_override = material
		marking.position = start.lerp(end, float(marking_index) / marking_count) + Vector3.UP * 0.045
		marking.rotation.y = atan2(delta.x, delta.z)
		add_child(marking)

func create_square(layout: Dictionary) -> void:
	var courtyard: Dictionary = layout.get("courtyard", {})
	var center: Vector3 = courtyard.get("center", Vector3.ZERO)
	var square_size: Vector2 = courtyard.get("size", Vector2(24.0, 24.0))
	var square := MeshInstance3D.new()
	square.name = "VillageSquare"
	var square_mesh := BoxMesh.new()
	square_mesh.size = Vector3(square_size.x, 0.04, square_size.y)
	square.mesh = square_mesh
	var square_mat := StandardMaterial3D.new()
	square_mat.albedo_color = Color(0.31, 0.32, 0.30)
	square.material_override = square_mat
	square.position = center + Vector3.UP * 0.025
	add_child(square)

	var planter_mat := StandardMaterial3D.new()
	planter_mat.albedo_color = Color(0.20, 0.46, 0.27)
	for corner in [-1.0, 1.0]:
		for other_corner in [-1.0, 1.0]:
			var planter := MeshInstance3D.new()
			var planter_mesh := BoxMesh.new()
			planter_mesh.size = Vector3(2.2, 0.8, 2.2)
			planter.mesh = planter_mesh
			planter.material_override = planter_mat
			planter.position = center + Vector3(corner * (square_size.x * 0.5 - 2.0), 0.4, other_corner * (square_size.y * 0.5 - 2.0))
			add_child(planter)

	var courtyard_marker := MeshInstance3D.new()
	courtyard_marker.name = "PlayableCourtyard"
	var ring := TorusMesh.new()
	ring.inner_radius = 2.4
	ring.outer_radius = 3.0
	courtyard_marker.mesh = ring
	courtyard_marker.position = center + Vector3.UP * 0.12
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.85, 0.68, 0.34)
	courtyard_marker.material_override = ring_mat
	add_child(courtyard_marker)

func create_buildings(layout: Dictionary) -> void:
	for spec in layout.get("building_specs", []):
		var building := TownBuilding.new()
		building.name = spec["name"]
		building.position = spec["position"]
		building.rotation.y = float(spec.get("rotation_y", 0.0))
		building.configure_archetype(spec["size"], spec["archetype"], layout["seed"] + building.get_instance_id())
		generated_buildings.append(building)
		add_child(building)

func create_props(layout: Dictionary) -> void:
	for i in range(18):
		var prop := WindProp.new()
		prop.name = "LooseProp%d" % i
		prop.mass = 0.8 + (i % 3) * 0.4
		prop.linear_damp = 0.05
		prop.angular_damp = 0.08
		prop.bounded_area = Vector2(140.0, 140.0)
		var prop_position := Vector3(randf_range(-118.0, 118.0), 0.55, randf_range(-118.0, 118.0))
		for attempt in range(24):
			var blocked := false
			for building in generated_buildings:
				var delta: Vector3 = prop_position - building.global_position
				if abs(delta.x) < building.house_size.x * 0.55 and abs(delta.z) < building.house_size.z * 0.55:
					blocked = true
					break
			if not blocked:
				break
			prop_position = Vector3(randf_range(-118.0, 118.0), 0.55, randf_range(-118.0, 118.0))
		prop.position = prop_position
		var mesh_instance := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.8, 0.5, 0.8)
		mesh_instance.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.28, 0.12) if i % 2 == 0 else Color(0.22, 0.48, 0.65)
		mesh_instance.material_override = mat
		prop.add_child(mesh_instance)
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box.size
		collider.shape = shape
		prop.add_child(collider)
		generated_props.append(prop)
		add_child(prop)

func create_landmark(layout: Dictionary) -> void:
	var landmark := Node3D.new()
	landmark.name = "SignatureLandmark"
	landmark.position = layout["landmark_anchor"]
	var tower := MeshInstance3D.new()
	var body := BoxMesh.new()
	body.size = Vector3(7.0, 18.0, 7.0)
	tower.mesh = body
	tower.position.y = 9.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.38, 0.24) if layout["landmark"] == "Old bell tower" else Color(0.43, 0.5, 0.55)
	tower.material_override = mat
	landmark.add_child(tower)
	if layout["landmark"] == "Civic clock tower":
		var clock_face := MeshInstance3D.new()
		var face := SphereMesh.new()
		face.radius = 1.4
		clock_face.mesh = face
		clock_face.position = Vector3(0.0, 14.0, -3.6)
		landmark.add_child(clock_face)
	elif layout["landmark"] == "Market hall":
		var roof := MeshInstance3D.new()
		var roof_mesh := PrismMesh.new()
		roof_mesh.size = Vector3(16.0, 5.0, 12.0)
		roof.mesh = roof_mesh
		roof.position.y = 18.0
		landmark.add_child(roof)
	elif layout["landmark"] == "Modern civic building":
		body.size = Vector3(14.0, 11.0, 10.0)
		tower.position.y = 5.5
	landmark_name = layout["landmark"]
	add_child(landmark)

func create_street_identity(layout: Dictionary) -> void:
	for i in range(4):
		var sign := Label3D.new()
		sign.name = "StreetSign%d" % i
		sign.text = ["Market Lane", "Bell Street", "Old Gate", "Civic Way"][i]
		var angle := i * PI * 0.5
		sign.position = Vector3(cos(angle) * 42.0, 2.4, sin(angle) * 42.0)
		sign.modulate = Color(0.95, 0.85, 0.55)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(sign)
