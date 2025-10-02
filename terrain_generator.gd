extends MeshInstance3D

# Exportable properties for customization
@export var terrain_size: Vector2 = Vector2(152, 152)  # Size of the terrain
@export var model_scale: float = 4.0  # Scale for models
@export var border_height_scale: float = 3.0  # Additional height scaling for border walls
@export var prefab_scenes: Array[PackedScene] = []  # Array to hold handcrafted prefabs
@export var prefab_count: int = 5  # Number of prefabs to place per generation
@export var tree_scenes: Array[PackedScene] = []
@export var tree_scale: float = 1.5
@export var tree_count: int = 20  # Number of trees to spawn
@export var prop_scenes: Array[PackedScene] = []
@export var prop_scale: float = 1.0
@export var prop_count: int = 20  # Number of props to spawn
@export var carrot_scene: PackedScene = preload("res://models/FoodModels/carrot.glb")
@export var carrot_scale: float = 1.0
@export var max_carrot_attempts: int = 50
@export var clearance_radius: float = 14.0
@export var sky_top_color: Color = Color(0.2, 0.6, 1.0)
@export var sky_horizon_color: Color = Color(0.5, 0.8, 1.0)
@export var sky_ground_color: Color = Color(0.9, 0.8, 0.6)
@export var ambient_light_color: Color = Color(1.0, 0.9, 0.8)
@export var ambient_light_energy: float = 1.2
@export var fog_enabled: bool = false
@export var fog_light_color: Color = Color(0.0, 0.46875, 0.583333, 1.0)
@export var fog_density: float = 0.5
@export var fog_sky_affect: float = 1.0
@export var fog_start_distance: float = 15.0
@export var disable_skybox: bool = false

# Preload Mini Arena models
var floor_scene: PackedScene = preload("res://models/ArenaModels/floor.glb")# Preload Mini Arena models
var floor_detail_scene: PackedScene = preload("res://models/ArenaModels/floor-detail.glb")
var border_straight_scene: PackedScene = preload("res://models/ArenaModels/border-straight.glb")
var border_corner_scene: PackedScene = preload("res://models/ArenaModels/border-corner.glb")

@onready var parent = get_parent()
@onready var player = get_node_or_null("/root/Level/Player")  # Player node may be null initially

var border_positions = []
var terrain_bounds = AABB()
var last_proximity_log_time: float
const PROXIMITY_LOG_INTERVAL = 1.0
var placed_prefab_bounds = []  # Store the bounding boxes of placed prefabs (AABB)
var placed_prefab_exclusion_zones = []  # Store the 2D exclusion zones for prefabs (Rect2)
var placed_prefabs_total = []  # Store all prefabs across level restarts
var placed_trees = []  # Store tree positions (Vector3)
var placed_props = []  # Store prop positions (Vector3)
var max_total_prefabs = 5  # Maximum total prefabs allowed
var floor_tiles = []  # Store references to floor tiles

func _ready():
	last_proximity_log_time = 0.0
	set_process(true)
	# Clear any existing mesh on this node
	mesh = null
	print("TerrainGenerator: Initialized (Simplified version without grid)")

func _process(_delta):
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		return
	check_player_proximity_to_borders()

func calculate_aabb(node: Node, position: Vector3, scale: Vector3) -> AABB:
	var aabb = AABB()
	var first = true

	# Recursively find all MeshInstance3D nodes
	var stack = [node]
	while stack:
		var current = stack.pop_back()
		if current is MeshInstance3D:
			var mesh_aabb = current.get_aabb()
			# Transform the AABB by the node's local transform (relative to the root)
			var local_transform = current.transform
			var transformed_aabb = local_transform * mesh_aabb
			# Apply the scale
			transformed_aabb.position *= scale
			transformed_aabb.size *= scale
			# Apply the position
			transformed_aabb.position += position
			if first:
				aabb = transformed_aabb
				first = false
			else:
				aabb = aabb.merge(transformed_aabb)
		for child in current.get_children():
			stack.append(child)

	return aabb if not first else AABB(Vector3.ZERO, Vector3.ZERO)

func base_height_at_pos(x: float, z: float) -> float:
	# For a flat terrain, return 0
	return 0.0

	# If you add height variation later (e.g., using a noise function):
	# var noise = FastNoiseLite.new()
	# noise.seed = randi()
	# noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	# noise.frequency = 0.05
	# var height = noise.get_noise_2d(x, z) * 5.0
	# return height

func generate_terrain():
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		print("Terrain generation skipped: Not in PLAYING state")
		return

	print("TerrainGenerator: Starting terrain generation (Simplified version without grid)")

	# Clear existing prefabs, trees, props, and floor tiles
	for prefab in placed_prefabs_total:
		if is_instance_valid(prefab):
			prefab.queue_free()
	for tile in floor_tiles:
		if is_instance_valid(tile):
			tile.queue_free()
	placed_prefabs_total.clear()
	placed_prefab_bounds.clear()
	placed_prefab_exclusion_zones.clear()
	placed_trees.clear()
	placed_props.clear()
	floor_tiles.clear()

	# Define play area bounds (used for prefabs, trees, and props)
	var border_thickness = 0.8  # Approximate thickness of border walls after scaling
	var play_area_min = Vector3(-terrain_size.x / 2 + border_thickness, 0, -terrain_size.y / 2 + border_thickness)
	var play_area_max = Vector3(terrain_size.x / 2 - border_thickness, 0, terrain_size.y / 2 - border_thickness)

	# Step 1: Place base floor tiles to cover the entire terrain
	# Determine the size of a single floor tile
	var floor_instance = floor_scene.instantiate()
	var mesh_instance = find_mesh_instance(floor_instance)
	var tile_size = 1.0  # Default size of floor.glb in Kenney's Mini Arena pack
	if mesh_instance:
		var aabb = mesh_instance.get_aabb()
		tile_size = max(aabb.size.x, aabb.size.z)  # Use the larger of width or depth
		print("Confirmed tile size from floor.glb: ", tile_size)
	floor_instance.queue_free()

	# Calculate the scaled tile size
	var scaled_tile_size = tile_size * model_scale
	# Calculate how many tiles are needed to cover the terrain
	var tiles_x = int(ceil(terrain_size.x / scaled_tile_size))
	var tiles_z = int(ceil(terrain_size.y / scaled_tile_size))
	print("Placing ", tiles_x, " x ", tiles_z, " tiles to cover terrain of size ", terrain_size)

	# Place floor tiles to cover the entire terrain
	for x in range(tiles_x):
		for z in range(tiles_z):
			var pos = Vector3(
				x * scaled_tile_size - terrain_size.x / 2 + scaled_tile_size / 2,
				base_height_at_pos(x * scaled_tile_size, z * scaled_tile_size),
				z * scaled_tile_size - terrain_size.y / 2 + scaled_tile_size / 2
			)
			var scene = floor_detail_scene if randf() < 0.1 else floor_scene  # 10% chance for floor-detail
			var tile = scene.instantiate()
			parent.call_deferred("add_child", tile)
			tile.call_deferred("set_global_position", pos)
			tile.call_deferred("set_scale", Vector3(model_scale, model_scale, model_scale))
			ensure_collision_shape(tile)
			set_collision_layers(tile)
			floor_tiles.append(tile)
			print("Placed ", "floor-detail" if scene == floor_detail_scene else "floor", " at world position: ", pos)

	# Step 2: Place borders
	place_border_walls()

	# Step 3: Place handcrafted prefabs
	if prefab_scenes.size() == 0:
		print("TerrainGenerator: No prefab scenes available to spawn")
	else:
		var placed_prefabs = []
		var prefabs_to_place = min(prefab_count, max_total_prefabs - placed_prefabs_total.size())
		for i in range(prefabs_to_place):
			var attempts = 0
			var max_attempts = 50
			var placed = false
			while attempts < max_attempts and not placed:
				attempts += 1
				# Randomly select a prefab
				var prefab_idx = randi() % prefab_scenes.size()
				var prefab_scene = prefab_scenes[prefab_idx]
				if not prefab_scene:
					continue

				# Randomly select a position within the play area
				var x = randf_range(play_area_min.x, play_area_max.x)
				var z = randf_range(play_area_min.z, play_area_max.z)
				var pos = Vector3(x, base_height_at_pos(x, z), z)

				# Instantiate the prefab to calculate its AABB
				var prefab = prefab_scene.instantiate()
				var prefab_aabb = calculate_aabb(prefab, pos, Vector3(model_scale, model_scale, model_scale))
				var prefab_bounds = prefab_aabb
				# Add a buffer for trees/props
				var buffer = 8.0  # 2 tiles buffer (assuming tile_size = 4.0)
				prefab_bounds = AABB(prefab_bounds.position - Vector3(buffer, 0, buffer), prefab_bounds.size + Vector3(buffer * 2, 0, buffer * 2))
				# Add an additional buffer for prefab-to-prefab overlap check
				var overlap_buffer = 8.0  # 2 tiles buffer
				var prefab_overlap_bounds = AABB(prefab_bounds.position - Vector3(overlap_buffer, 0, overlap_buffer), prefab_bounds.size + Vector3(overlap_buffer * 2, 0, overlap_buffer * 2))
				print("Prefab ", i, " bounding box: position=", prefab_bounds.position, ", size=", prefab_bounds.size)
				print("Prefab ", i, " overlap bounding box: position=", prefab_overlap_bounds.position, ", size=", prefab_overlap_bounds.size)

				# Check if the prefab would be outside the play area
				if (prefab_bounds.position.x < play_area_min.x or
					prefab_bounds.position.z < play_area_min.z or
					prefab_bounds.position.x + prefab_bounds.size.x > play_area_max.x or
					prefab_bounds.position.z + prefab_bounds.size.z > play_area_max.z):
					prefab.queue_free()
					continue

				# Check if the prefab overlaps with any already placed prefabs (with the buffer)
				var too_close = false
				for existing_bounds in placed_prefab_bounds:
					var existing_overlap_bounds = AABB(existing_bounds.position - Vector3(overlap_buffer, 0, overlap_buffer), existing_bounds.size + Vector3(overlap_buffer * 2, 0, overlap_buffer * 2))
					if prefab_bounds.intersects(existing_overlap_bounds):
						too_close = true
						print("Prefab ", i, " at position (", x, ", ", z, ") is too close to an existing prefab")
						break
				if too_close:
					prefab.queue_free()
					continue

				# Place the prefab
				parent.call_deferred("add_child", prefab)
				prefab.call_deferred("set_global_position", pos)
				prefab.call_deferred("set_scale", Vector3(model_scale, model_scale, model_scale))
				# Do NOT call ensure_collision_shape on the prefab, as its parts already have collision shapes
				call_deferred("set_collision_layers", prefab)
				placed_prefabs.append({"x": x, "z": z})
				placed_prefab_bounds.append(prefab_bounds)
				placed_prefab_exclusion_zones.append(Rect2(prefab_bounds.position.x, prefab_bounds.position.z, prefab_bounds.size.x, prefab_bounds.size.z))
				placed_prefabs_total.append(prefab)
				placed = true
				print("Placed prefab at world position: ", pos)

	# Step 4: Place trees with random sampling
	if tree_scenes.size() == 0:
		print("TerrainGenerator: No tree scenes available to spawn")
	else:
		var tree_attempts = 0
		var tree_max_attempts = 100
		var trees_placed = 0
		while trees_placed < tree_count and tree_attempts < tree_max_attempts:
			tree_attempts += 1
			var x = randf_range(play_area_min.x, play_area_max.x)
			var z = randf_range(play_area_min.z, play_area_max.z)
			var pos = Vector3(x, base_height_at_pos(x, z), z)
			var pos_2d = Vector2(x, z)

			# Check if the position is inside any prefab's 2D exclusion zone
			var too_close_to_prefab = false
			for exclusion_zone in placed_prefab_exclusion_zones:
				if exclusion_zone.has_point(pos_2d):
					too_close_to_prefab = true
					break
			if too_close_to_prefab:
				continue

			# Check if the position is too close to existing trees
			var too_close_to_tree = false
			for tree_pos in placed_trees:
				if pos.distance_to(tree_pos) < 8.0:  # 2 tiles minimum distance (assuming tile_size = 4.0)
					too_close_to_tree = true
					break
			if too_close_to_tree:
				continue

			# Place the tree
			var tree = tree_scenes[randi() % tree_scenes.size()].instantiate()
			if tree:
				parent.add_child(tree)
				tree.global_position = pos
				tree.scale = Vector3(tree_scale * model_scale, tree_scale * model_scale, tree_scale * model_scale)
				tree.rotate_y(randf() * 2 * PI)
				ensure_collision_shape(tree)
				set_collision_layers(tree)
				placed_trees.append(pos)
				trees_placed += 1
				print("Tree spawned at: ", pos)
			else:
				print("Warning: Failed to instantiate tree at position: ", pos)

		if trees_placed < tree_count:
			print("Warning: Only placed ", trees_placed, " trees out of ", tree_count, " due to space constraints")

	# Step 5: Place props with random sampling
	if prop_scenes.size() == 0:
		print("TerrainGenerator: No prop scenes available to spawn")
	else:
		var prop_attempts = 0
		var prop_max_attempts = 100
		var props_placed = 0
		while props_placed < prop_count and prop_attempts < prop_max_attempts:
			prop_attempts += 1
			var x = randf_range(play_area_min.x, play_area_max.x)
			var z = randf_range(play_area_min.z, play_area_max.z)
			var pos = Vector3(x, base_height_at_pos(x, z), z)
			var pos_2d = Vector2(x, z)

			# Check if the position is inside any prefab's 2D exclusion zone
			var too_close_to_prefab = false
			for exclusion_zone in placed_prefab_exclusion_zones:
				if exclusion_zone.has_point(pos_2d):
					too_close_to_prefab = true
					break
			if too_close_to_prefab:
				continue

			# Check if the position is too close to existing trees or props
			var too_close_to_tree = false
			for tree_pos in placed_trees:
				if pos.distance_to(tree_pos) < 8.0:  # 2 tiles minimum distance
					too_close_to_tree = true
					break
			if too_close_to_tree:
				continue

			var too_close_to_prop = false
			for prop_pos in placed_props:
				if pos.distance_to(prop_pos) < 8.0:  # 2 tiles minimum distance
					too_close_to_prop = true
					break
			if too_close_to_prop:
				continue

			# Place the prop
			var prop = prop_scenes[randi() % prop_scenes.size()].instantiate()
			if prop:
				parent.add_child(prop)
				prop.global_position = pos
				prop.scale = Vector3(prop_scale * model_scale, prop_scale * model_scale, prop_scale * model_scale)
				prop.rotate_y(randf() * 2 * PI)
				ensure_collision_shape(prop)
				set_collision_layers(prop)
				placed_props.append(pos)
				props_placed += 1
				print("Prop spawned at: ", pos)
			else:
				print("Warning: Failed to instantiate prop at position: ", pos)

		if props_placed < prop_count:
			print("Warning: Only placed ", props_placed, " props out of ", prop_count, " due to space constraints")

	# Step 6: Update terrain bounds
	terrain_bounds = AABB(Vector3(-terrain_size.x / 2, 0.0, -terrain_size.y / 2), Vector3(terrain_size.x, 4.0, terrain_size.y))
	print("Terrain bounds: ", terrain_bounds)

	# Step 7: Generate world environment and lighting
	generate_world_environment()
	generate_directional_light()

	# Note: Carrot spawning is handled separately via spawn_carrot(player_pos)

func spawn_carrot(player_pos: Vector3):
	if not carrot_scene:
		return

	var attempts = 0
	var spawned = false
	var play_area_min = Vector3(-terrain_size.x / 2 + 0.8, 0, -terrain_size.y / 2 + 0.8)
	var play_area_max = Vector3(terrain_size.x / 2 - 0.8, 0, terrain_size.y / 2 - 0.8)

	while not spawned and attempts < max_carrot_attempts:
		attempts += 1
		var x = randf_range(play_area_min.x, play_area_max.x)
		var z = randf_range(play_area_min.z, play_area_max.z)
		var height = base_height_at_pos(x, z)
		var new_position = Vector3(x, height, z)
		var pos_2d = Vector2(x, z)

		# Check if the position is inside any prefab's 2D exclusion zone
		var too_close_to_prefab = false
		for exclusion_zone in placed_prefab_exclusion_zones:
			if exclusion_zone.has_point(pos_2d):
				too_close_to_prefab = true
				break
		if too_close_to_prefab:
			continue

		# Check distance to border
		var distance_to_border = min(
			abs(new_position.x - (-terrain_size.x / 2)),
			abs(new_position.x - (terrain_size.x / 2)),
			abs(new_position.z - (-terrain_size.y / 2)),
			abs(new_position.z - (terrain_size.y / 2))
		)
		if distance_to_border < clearance_radius:
			continue

		# Check distance to player
		var distance_to_player = new_position.distance_to(player_pos)
		if distance_to_player > 10.0:
			var carrot = carrot_scene.instantiate()
			carrot.name = "Carrot"
			var pick_up_area = Area3D.new()
			var collision_shape = CollisionShape3D.new()
			collision_shape.shape = SphereShape3D.new()
			collision_shape.shape.radius = 1.0
			pick_up_area.name = "PickUpArea"
			pick_up_area.add_child(collision_shape)
			carrot.add_child(pick_up_area)
			var carrot_script = load("res://Carrot.gd")
			carrot.set_script(carrot_script)
			parent.add_child(carrot)
			carrot.global_position = new_position
			carrot.scale = Vector3(carrot_scale * model_scale, carrot_scale * model_scale, carrot_scale * model_scale)
			ensure_collision_shape(carrot)
			set_collision_layers(carrot)
			spawned = true
			print("Carrot spawned at: ", new_position)

func get_height_at_position(x: float, z: float) -> float:
	return base_height_at_pos(x, z)

func find_valid_spawn_position() -> Vector3:
	var center_pos = Vector3(2.0, 0.0, 2.0)  # Default spawn position
	var attempts = 0
	var max_attempts = 50
	var spawned = false
	var new_position = center_pos
	var play_area_min = Vector3(-terrain_size.x / 2 + 0.8, 0, -terrain_size.y / 2 + 0.8)
	var play_area_max = Vector3(terrain_size.x / 2 - 0.8, 0, terrain_size.y / 2 - 0.8)

	while not spawned and attempts < max_attempts:
		attempts += 1
		var too_close_to_prefab = false
		for prefab_bounds in placed_prefab_bounds:
			if prefab_bounds.has_point(new_position):
				too_close_to_prefab = true
				break
		if too_close_to_prefab:
			# Try a new position within the play area
			var x = randf_range(play_area_min.x, play_area_max.x)
			var z = randf_range(play_area_min.z, play_area_max.z)
			new_position = Vector3(x, base_height_at_pos(x, z), z)
			continue
		spawned = true
	return new_position

func get_spawn_position() -> Vector3:
	var center_x = 0.0
	var center_z = 0.0
	var spawn_y = base_height_at_pos(center_x, center_z)
	return find_valid_spawn_position()

func ensure_collision_shape(node: Node):
	# Check if the node or its children already have a collision shape
	var has_collision = false
	for child in node.get_children():
		if child is CollisionShape3D:
			has_collision = true
			break
		elif child is Node3D:
			for subchild in child.get_children():
				if subchild is CollisionShape3D:
					has_collision = true
					break
	if not has_collision:
		var static_body = StaticBody3D.new()
		var collision_shape = CollisionShape3D.new()
		
		# Use a flat BoxShape3D for floor-detail.glb to ignore bumps/rocks
		if "floor-detail" in node.name.to_lower():
			var box_shape = BoxShape3D.new()
			# Base dimensions of floor-detail.glb: 1.0 x 0.07 x 1.0
			var scaled_width = 1.0 * model_scale / 2  # Half for extents
			var scaled_height = 0.07 * model_scale / 2
			var scaled_depth = 1.0 * model_scale / 2
			box_shape.extents = Vector3(scaled_width, scaled_height, scaled_depth)
			collision_shape.shape = box_shape
		else:
			# Use trimesh for other models
			var mesh_instance = null
			for child in node.get_children():
				if child is MeshInstance3D:
					mesh_instance = child
					break
			if mesh_instance and mesh_instance.mesh:
				var trimesh_shape = ConcavePolygonShape3D.new()
				var faces = mesh_instance.mesh.get_faces()
				if faces.size() > 0:
					trimesh_shape.set_faces(faces)
					collision_shape.shape = trimesh_shape
				else:
					# Fallback to a box shape if trimesh fails
					var box_shape = BoxShape3D.new()
					box_shape.extents = Vector3(0.5 * model_scale, 0.5 * model_scale, 0.5 * model_scale)
					collision_shape.shape = box_shape
			else:
				# Fallback to a box shape if no mesh is found
				var box_shape = BoxShape3D.new()
				box_shape.extents = Vector3(0.5 * model_scale, 0.5 * model_scale, 0.5 * model_scale)
				collision_shape.shape = box_shape

		static_body.add_child(collision_shape)
		node.call_deferred("add_child", static_body)
		static_body.call_deferred("set_owner", node)

func set_collision_layers(node: Node):
	# Recursively set collision layers and masks for all StaticBody3D nodes
	if node is StaticBody3D:
		node.collision_layer = 1  # Match the player's layer
		node.collision_mask = 3   # Match the player's mask (collides with layers 1 and 2)
	for child in node.get_children():
		set_collision_layers(child)

func place_border_walls():
	# Clear existing border positions
	border_positions.clear()

	# Place border-straight along edges
	var side_length = int(terrain_size.x / (1.0 * model_scale))  # 1.0 is the base size of border-straight.glb
	for i in range(side_length):
		# North border
		var pos_n = Vector3(i * model_scale - terrain_size.x / 2 + model_scale / 2, 0, terrain_size.y / 2 - model_scale / 2)
		var border_n = border_straight_scene.instantiate()
		parent.call_deferred("add_child", border_n)
		border_n.call_deferred("set_global_position", pos_n)
		border_n.call_deferred("set", "rotation_degrees", Vector3(0, 0, 0))
		border_n.call_deferred("set_scale", Vector3(model_scale, model_scale * border_height_scale, model_scale))
		ensure_collision_shape(border_n)
		call_deferred("set_collision_layers", border_n)
		if i == side_length / 2:
			border_positions.append(pos_n)

		# South border
		var pos_s = Vector3(i * model_scale - terrain_size.x / 2 + model_scale / 2, 0, -terrain_size.y / 2 + model_scale / 2)
		var border_s = border_straight_scene.instantiate()
		parent.call_deferred("add_child", border_s)
		border_s.call_deferred("set_global_position", pos_s)
		border_s.call_deferred("set", "rotation_degrees", Vector3(0, 180, 0))
		border_s.call_deferred("set_scale", Vector3(model_scale, model_scale * border_height_scale, model_scale))
		ensure_collision_shape(border_s)
		call_deferred("set_collision_layers", border_s)
		if i == side_length / 2:
			border_positions.append(pos_s)

		# East border
		var pos_e = Vector3(terrain_size.x / 2 - model_scale / 2, 0, i * model_scale - terrain_size.y / 2 + model_scale / 2)
		var border_e = border_straight_scene.instantiate()
		parent.call_deferred("add_child", border_e)
		border_e.call_deferred("set_global_position", pos_e)
		border_e.call_deferred("set", "rotation_degrees", Vector3(0, 90, 0))
		border_e.call_deferred("set_scale", Vector3(model_scale, model_scale * border_height_scale, model_scale))
		ensure_collision_shape(border_e)
		call_deferred("set_collision_layers", border_e)
		if i == side_length / 2:
			border_positions.append(pos_e)

		# West border
		var pos_w = Vector3(-terrain_size.x / 2 + model_scale / 2, 0, i * model_scale - terrain_size.y / 2 + model_scale / 2)
		var border_w = border_straight_scene.instantiate()
		parent.call_deferred("add_child", border_w)
		border_w.call_deferred("set_global_position", pos_w)
		border_w.call_deferred("set", "rotation_degrees", Vector3(0, 270, 0))
		border_w.call_deferred("set_scale", Vector3(model_scale, model_scale * border_height_scale, model_scale))
		ensure_collision_shape(border_w)
		call_deferred("set_collision_layers", border_w)
		if i == side_length / 2:
			border_positions.append(pos_w)

	# Place border corners
	var corners = [
		{"pos": Vector3(-terrain_size.x / 2 + model_scale / 2, 0, terrain_size.y / 2 - model_scale / 2), "rot": 0.0},    # NW
		{"pos": Vector3(terrain_size.x / 2 - model_scale / 2, 0, terrain_size.y / 2 - model_scale / 2), "rot": 90.0},   # NE
		{"pos": Vector3(terrain_size.x / 2 - model_scale / 2, 0, -terrain_size.y / 2 + model_scale / 2), "rot": 180.0}, # SE
		{"pos": Vector3(-terrain_size.x / 2 + model_scale / 2, 0, -terrain_size.y / 2 + model_scale / 2), "rot": 270.0}  # SW
	]
	for corner in corners:
		var border = border_corner_scene.instantiate()
		parent.call_deferred("add_child", border)
		border.call_deferred("set_global_position", corner.pos)
		border.call_deferred("set", "rotation_degrees", Vector3(0, corner.rot, 0))
		border.call_deferred("set_scale", Vector3(model_scale, model_scale * border_height_scale, model_scale))
		ensure_collision_shape(border)
		call_deferred("set_collision_layers", border)

func check_player_proximity_to_borders():
	if not player or not border_positions:
		return
	var player_pos = player.global_transform.origin
	var proximity_threshold = 5.0
	var current_time = Time.get_ticks_msec() / 1000.0
	for i in border_positions.size():
		var border_pos = border_positions[i]
		if player_pos.distance_to(border_pos) < proximity_threshold:
			if current_time - last_proximity_log_time >= PROXIMITY_LOG_INTERVAL:
				print("Player is near border side ", i, " at position ", border_pos)
				last_proximity_log_time = current_time

func generate_world_environment():
	var world_env = WorldEnvironment.new()
	var environment = Environment.new()
	
	var sky = Sky.new()
	var sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = sky_top_color
	sky_material.sky_horizon_color = sky_horizon_color
	sky_material.ground_bottom_color = sky_ground_color
	sky_material.ground_horizon_color = sky_ground_color
	sky_material.sun_angle_max = 30.0
	sky_material.sun_curve = 0.05
	sky.set_material(sky_material)
	
	if disable_skybox:
		environment.background_mode = Environment.BG_CLEAR_COLOR
		environment.background_color = fog_light_color
	else:
		environment.set_sky(sky)
		environment.background_mode = Environment.BG_SKY
	
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if not disable_skybox else Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = ambient_light_color
	environment.ambient_light_energy = ambient_light_energy
	
	if fog_enabled:
		environment.volumetric_fog_enabled = true
		environment.volumetric_fog_albedo = fog_light_color
		environment.volumetric_fog_density = fog_density
		environment.volumetric_fog_sky_affect = fog_sky_affect
		environment.volumetric_fog_length = fog_start_distance
	
	world_env.environment = environment
	parent.add_child(world_env)
	print("WorldEnvironment generated with", " skybox" if not disable_skybox else " no skybox", " and fog")

func generate_directional_light():
	var light = DirectionalLight3D.new()
	light.light_color = Color(1.0, 0.9, 0.8, 0.2)
	light.light_energy = 0.7
	light.rotation_degrees = Vector3(-45, 45, 0)
	light.shadow_enabled = false  # No shadows
	parent.add_child(light)
	print("DirectionalLight3D added with no shadows, energy: ", light.light_energy)

# Helper function to find a MeshInstance3D in a node or its children
func find_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		if child is MeshInstance3D:
			return child
		var found = find_mesh_instance(child)
		if found:
			return found
	return null
