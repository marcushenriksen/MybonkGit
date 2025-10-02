extends Node3D

func _ready():
	call_deferred("_deferred_ready")

func _deferred_ready():
	print("Level.gd: _deferred_ready() started")
	await get_tree().process_frame
	
	GameState.current_game_mode = GameState.GameMode.PLAYING
	print("Game mode set to: ", GameState.GameMode.keys()[GameState.current_game_mode])
	
	var terrain_body_scene = preload("res://TerrainBody.tscn")
	if not terrain_body_scene:
		print("Error: TerrainBody.tscn not found, using fallback player spawn")
		var player_scene = preload("res://Player.tscn")
		var player = player_scene.instantiate()
		add_child(player)
		player.global_position = Vector3(0, 0.1, 0)
		print("Player spawned at fallback: ", player.global_position)
		player.add_to_group("player")
	else:
		var terrain_body = terrain_body_scene.instantiate()
		add_child(terrain_body)
		print("Level.gd: Instantiated TerrainBody")
		var terrain_generator = terrain_body.get_node("Terrain")
		if not terrain_generator:
			print("Error: Terrain node not found in TerrainBody")
			terrain_body.queue_free()
			var player_scene = preload("res://Player.tscn")
			var player = player_scene.instantiate()
			add_child(player)
			player.global_position = Vector3(0, 0.1, 0)
			print("Player spawned at fallback: ", player.global_position)
			player.add_to_group("player")
		else:
			var player_scene = preload("res://Player.tscn")
			var player = player_scene.instantiate()
			add_child(player)
			terrain_generator.player = player
			terrain_generator.generate_terrain()  # Generate terrain first
			player.global_position = terrain_generator.get_spawn_position()  # Spawn on terrain
			print("Player spawned at: ", player.global_position)
			player.add_to_group("player")
			# Print dimensions of all models after terrain generation
			print_model_dimensions(terrain_body)

			var enemy_spawner_scene = preload("res://EnemySpawner.tscn")
			if not enemy_spawner_scene:
				print("Error: EnemySpawner.tscn not found")
			else:
				var enemy_spawner = enemy_spawner_scene.instantiate()
				add_child(enemy_spawner)
				print("Level.gd: Instantiated EnemySpawner")

	GameState.show_ui()

func print_model_dimensions(terrain_body: Node):
	# Loop through all children of TerrainBody (or its Terrain node)
	for child in terrain_body.get_children():
		# Skip the Terrain node itself, as it might not have a MeshInstance3D
		if child.name == "Terrain":
			# Check children of the Terrain node (where models are likely placed)
			for sub_child in child.get_children():
				var mesh_instance = find_mesh_instance(sub_child)
				if mesh_instance:
					var aabb = mesh_instance.get_aabb()
					var dimensions = aabb.size
					print("Model: ", sub_child.name, " - Dimensions (width, height, depth): ", dimensions)
		else:
			# Check other children of TerrainBody (e.g., trees, props)
			var mesh_instance = find_mesh_instance(child)
			if mesh_instance:
				var aabb = mesh_instance.get_aabb()
				var dimensions = aabb.size
				print("Model: ", child.name, " - Dimensions (width, height, depth): ", dimensions)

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

func on_player_died():
	var death_popup = load("res://DeathPopup.gd").new(GameState.coins_collected_this_run)
	get_tree().root.add_child(death_popup)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
