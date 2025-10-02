# EnemySpawner.gd
extends Node

# Enemy configurations
@export var enemy_types: Array[PackedScene] = []  # Array of enemy scenes (e.g., Ghost, Skeleton)
@export var wave_size: int = 3
@export var min_spawn_distance: float = 15.0
@export var max_spawn_distance: float = 30.0
@export var wave_interval: float = 10.0

# Terrain boundaries (set by terrain_generator.gd)
var terrain_min_x: float = -25.0
var terrain_max_x: float = 25.0
var terrain_min_z: float = -25.0
var terrain_max_z: float = 25.0

var player = null
var terrain_generator = null
var wave_timer: float = 0.0
var time_since_player_spawn: float = 0.0
var skeleton_spawn_delay: float = 20.0  # Delay before Skeleton starts spawning

func _ready():
	# Find the player
	player = get_tree().get_nodes_in_group("player").front()
	if not player:
		print("Error: Player not found in EnemySpawner")
		set_process(false)
		return
	
	# Find the terrain generator
	terrain_generator = get_node_or_null("/root/Level/TerrainBody/Terrain")
	if not terrain_generator:
		print("Error: Terrain not found in EnemySpawner")
	
	# Initialize wave timer
	wave_timer = wave_interval
	time_since_player_spawn = 0.0
	set_process(true)

func _process(delta):
	if not player or not terrain_generator:
		return
	
	# Only spawn enemies during the PLAYING state
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		return
	
	time_since_player_spawn += delta
	wave_timer -= delta
	if wave_timer <= 0:
		spawn_wave()
		wave_timer = wave_interval

func spawn_wave():
	for i in range(wave_size):
		if enemy_types.is_empty():
			print("Error: No enemy types defined in EnemySpawner")
			return
		
		# Select enemy type based on time since player spawn
		var enemy_type_index = 0
		if time_since_player_spawn > 60.0:  # After 60 seconds, allow all enemy types
			enemy_type_index = randi() % enemy_types.size()
		elif time_since_player_spawn > skeleton_spawn_delay:  # After 20 seconds, allow Ghost and Skeleton
			enemy_type_index = randi() % enemy_types.size()
		# Otherwise (before 20 seconds), use only the first enemy type (Ghost)
		
		var enemy_scene = enemy_types[enemy_type_index]
		if not enemy_scene:
			print("Error: Invalid enemy scene at index ", enemy_type_index)
			continue
		
		var enemy = enemy_scene.instantiate()
		if enemy:
			get_parent().add_child(enemy)  # Add to scene tree first
			var spawn_pos = get_random_spawn_position()
			enemy.global_position = spawn_pos  # Set position after adding to tree
			print("Spawned enemy ", enemy.name, " at: ", enemy.global_position)  # Removed hitbox reference
		else:
			print("Error: Failed to instantiate enemy")

func get_random_spawn_position() -> Vector3:
	var player_pos = player.global_position if player else Vector3(0, 0, 0)
	var max_attempts = 200
	var attempts = 0
	var spawn_pos = Vector3.ZERO

	while attempts < max_attempts:
		# Generate a random angle and distance
		var angle = randf_range(0, 2 * PI)
		var distance = randf_range(min_spawn_distance, max_spawn_distance)
		
		# Calculate spawn position relative to player
		var offset_x = cos(angle) * distance
		var offset_z = sin(angle) * distance
		spawn_pos = Vector3(player_pos.x + offset_x, 0.1, player_pos.z + offset_z)  # Initial spawn height at terrain level (Y=0.1)

		# Check if the spawn position is within terrain bounds
		if (spawn_pos.x >= terrain_min_x and spawn_pos.x <= terrain_max_x and
			spawn_pos.z >= terrain_min_z and spawn_pos.z <= terrain_max_z):
			break
		
		attempts += 1

	if attempts >= max_attempts:
		# Fallback: Clamp the position to the terrain bounds
		spawn_pos.x = clamp(spawn_pos.x, terrain_min_x, terrain_max_x)
		spawn_pos.z = clamp(spawn_pos.z, terrain_min_z, terrain_max_z)
		spawn_pos.y = 0.1  # Ensure Y is at terrain level
		print("Warning: Max attempts reached, clamping enemy spawn position to terrain bounds: ", spawn_pos)

	return spawn_pos
