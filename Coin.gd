# Coin.gd
extends Node3D

var rotation_speed: float = 2.0  # Speed of rotation in radians per second
var coin_value: int = 1  # Number of coins this pickup is worth (set by EnemyBase.gd)
var is_active: bool = true  # Whether the coin can be collected
var collection_radius: float = 0.8  # Radius inside which the coin is collected and disappears
var away_distance: float = 2.0  # Distance to move away
var away_duration: float = 0.3  # Duration of the away movement
var toward_speed: float = 6.0  # Speed at which the coin moves toward the player
var max_toward_duration: float = 1.0  # Maximum time to chase the player before forcing collection

var mesh_instance: MeshInstance3D = null  # Will be set dynamically based on the model
var pick_up_area: Area3D = null  # Will be set dynamically
var is_moving_away: bool = false  # Track if the coin is in the initial away phase
var move_toward_player: bool = false  # Track if the coin should move toward the player
var player: Node = null  # Reference to the player for animation
var initial_player_position: Vector3 = Vector3.ZERO  # Store player's position when animation starts
var is_collection_locked: bool = false  # Flag to ensure collection after animation starts
var toward_timer: float = 0.0  # Timer to track how long the coin has been chasing the player
var last_pickup_range: float = -1.0  # Track the last known pickup range to avoid unnecessary updates

func _ready():
	# Find the MeshInstance3D (name depends on the model: coin-bronze, coin-silver, etc.)
	for child in get_children():
		if child is MeshInstance3D:
			mesh_instance = child
			mesh_instance.visible = true
			break
	if not mesh_instance:
		print("Error: No MeshInstance3D found in coin at: ", global_position)

	# Find or create the PickUpArea
	pick_up_area = get_node_or_null("PickUpArea") as Area3D
	if not pick_up_area:
		# Add PickUpArea dynamically if not present
		pick_up_area = Area3D.new()
		pick_up_area.name = "PickUpArea"
		var collision_shape = CollisionShape3D.new()
		var sphere_shape = SphereShape3D.new()
		sphere_shape.radius = PlayerStats.pickup_range  # Use PlayerStats.pickup_range
		collision_shape.shape = sphere_shape
		pick_up_area.add_child(collision_shape)
		add_child(pick_up_area)
	
	# Defer the configuration of monitoring and monitorable to avoid physics conflicts
	call_deferred("_setup_pickup_area")

	# Scale the coin to the previously set size (1.2)
	scale = Vector3(1.2, 1.2, 1.2)

	print("Coin initialized at: ", global_position, " with value: ", coin_value)
	get_viewport().debug_draw = Viewport.DEBUG_DRAW_DISABLED

func _setup_pickup_area():
	# Configure the PickUpArea using set_deferred to avoid physics conflicts
	if pick_up_area:
		pick_up_area.set_deferred("monitoring", true)
		pick_up_area.set_deferred("monitorable", true)
		pick_up_area.connect("body_entered", Callable(self, "_on_area_body_entered"))
		# Update the collision shape radius based on PlayerStats.pickup_range
		update_pickup_radius()
	else:
		print("Error: pick_up_area is null when setting up in deferred call at: ", global_position)

func update_pickup_radius():
	if pick_up_area:
		# Only update if the pickup range has changed
		if PlayerStats.pickup_range != last_pickup_range:
			for child in pick_up_area.get_children():
				if child is CollisionShape3D and child.shape is SphereShape3D:
					child.shape.radius = PlayerStats.pickup_range
					print("Updated coin pickup radius to: ", PlayerStats.pickup_range)
			last_pickup_range = PlayerStats.pickup_range

func _process(delta):
	# Only process rotation, movement, and radius updates during the PLAYING state
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		return
	
	if is_active:
		# Rotate the coin
		rotate_y(rotation_speed * delta)
		
		# Handle movement phases
		player = get_node_or_null("/root/Level/Player")  # Reverted to original working path
		if player and is_instance_valid(player):
			# Update the pickup radius only if it has changed
			update_pickup_radius()
			var distance_to_player = global_position.distance_to(player.global_position)
			# Use PlayerStats.pickup_range for the distance check
			if distance_to_player <= PlayerStats.pickup_range and not is_moving_away and not move_toward_player:
				start_pickup_animation()
			
			# Dynamic toward movement
			if move_toward_player:
				var direction = (player.global_position - global_position).normalized()
				global_position += direction * toward_speed * delta
				toward_timer += delta

				# Check distance to player for collection
				if distance_to_player <= collection_radius and is_collection_locked:
					collect_coin()
				# Force collection if the timer exceeds max duration
				elif toward_timer >= max_toward_duration:
					collect_coin()

func start_pickup_animation():
	if not is_active or is_moving_away or move_toward_player:
		return

	is_moving_away = true
	is_collection_locked = true  # Lock collection once animation starts
	initial_player_position = player.global_position  # Store the player's position for the away phase
	# Phase 1: Move away from the player with easing
	var direction = (global_position - initial_player_position).normalized()
	var away_position = global_position + direction * away_distance
	var away_tween = create_tween()
	away_tween.tween_property(self, "global_position", away_position, away_duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	await away_tween.finished

	is_moving_away = false
	move_toward_player = true
	toward_timer = 0.0  # Reset timer for toward phase

func collect_coin():
	if not is_active or not is_collection_locked:
		return
	is_active = false
	# Add coins to PlayerStats via GameState
	GameState.add_coins(coin_value)
	print("Collected ", coin_value, " coin(s) at: ", global_position, " Total coins: ", PlayerStats.coins)
	# Hide and disable
	if mesh_instance:
		mesh_instance.visible = false
	if pick_up_area:
		pick_up_area.set_deferred("monitoring", false)
		pick_up_area.set_deferred("monitorable", false)
		# Hide the collision shape if debug drawing is on
		for child in pick_up_area.get_children():
			if child is CollisionShape3D:
				child.visible = false
	# Remove the coin
	queue_free()

func _on_area_body_entered(body):
	# Only allow pickup detection during the PLAYING state
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		return
	
	if body.name == "Player" and is_active:
		# No immediate collection; let _process handle the animation
		pass  # The coin will start moving when the player is within the pickup radius
