# Carrot.gd
extends Node3D

var rotation_speed: float = 1.0  # Speed of rotation in radians per second
var regeneration_amount: float = 5.0  # Health to regenerate
var respawn_time: float = 60.0  # 1 minute in seconds
var is_active: bool = true  # Whether the carrot can be collected
var terrain_generator = null  # Reference to Terrain_generator for repositioning
var last_pickup_range: float = -1.0  # Track the last known pickup range to avoid unnecessary updates

@onready var mesh_instance = $carrot  # Adjust based on carrot.glb structure
@onready var pick_up_area = $PickUpArea
@onready var timer = Timer.new()

func _ready():
	# Setup the timer
	timer.wait_time = respawn_time
	timer.one_shot = true
	timer.connect("timeout", Callable(self, "_on_timer_timeout"))
	add_child(timer)
	
	# Ensure the mesh and area are visible/enabled initially
	if mesh_instance:
		mesh_instance.visible = true
	if pick_up_area:
		# Update the collision shape radius based on PlayerStats.pickup_range
		update_pickup_radius()
		pick_up_area.monitoring = true
		pick_up_area.monitorable = true
		pick_up_area.connect("body_entered", Callable(self, "_on_area_body_entered"))  # Ensure signal is connected
	
	# Find the Terrain_generator for repositioning
	terrain_generator = get_node_or_null("/root/Level/TerrainBody/Terrain")
	if not terrain_generator:
		print("Warning: Terrain_generator not found for carrot repositioning at: ", global_position)

	print("Carrot initialized at: ", global_position)
	# Disable debug collision drawing for this node
	get_viewport().debug_draw = Viewport.DEBUG_DRAW_DISABLED

func update_pickup_radius():
	if pick_up_area:
		# Only update if the pickup range has changed
		if PlayerStats.pickup_range != last_pickup_range:
			for child in pick_up_area.get_children():
				if child is CollisionShape3D and child.shape is SphereShape3D:
					child.shape.radius = PlayerStats.pickup_range
					print("Updated carrot pickup radius to: ", PlayerStats.pickup_range)
			last_pickup_range = PlayerStats.pickup_range

func _process(delta):
	# Only process rotation and radius updates during the PLAYING state
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		return
	
	if is_active:
		rotate_y(rotation_speed * delta)
	# Update the pickup radius only if it has changed
	update_pickup_radius()

func _on_area_body_entered(body):
	# Only allow pickup during the PLAYING state
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		return
	
	if body.name == "Player" and is_active:
		print("Player detected near carrot at: ", global_position)
		is_active = false
		# Regenerate health for the player
		if body.has_method("regenerate_health"):
			body.regenerate_health(regeneration_amount)
			print("Regenerated ", regeneration_amount, " health for player")
		# Hide and fully disable using deferred calls
		if mesh_instance:
			mesh_instance.visible = false
		if pick_up_area:
			pick_up_area.set_deferred("monitoring", false)
			pick_up_area.set_deferred("monitorable", false)
			# Hide the collision shape if debug drawing is on
			for child in pick_up_area.get_children():
				if child is CollisionShape3D:
					child.visible = false
		print("Carrot hidden and disabled at: ", global_position)
		# Start the respawn timer
		timer.start()
		print("Respawn timer started for ", respawn_time, " seconds")

func _on_timer_timeout():
	# Only respawn during the PLAYING state
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		print("Carrot respawn skipped: Not in PLAYING state")
		timer.start()  # Restart the timer to try again later
		return
	
	# Reposition the carrot
	if terrain_generator and terrain_generator.has_method("find_valid_position"):
		var new_position = terrain_generator.find_valid_position()
		if new_position != Vector3.ZERO:
			global_position = new_position
			print("Carrot repositioned to: ", global_position)
		else:
			print("Failed to find a valid position for carrot respawn")
	else:
		print("Cannot reposition carrot: Terrain_generator or method not available")
	
	# Re-enable the carrot
	is_active = true
	if mesh_instance:
		mesh_instance.visible = true
	if pick_up_area:
		pick_up_area.set_deferred("monitoring", true)
		pick_up_area.set_deferred("monitorable", true)
		# Re-enable visibility of the collision shape
		for child in pick_up_area.get_children():
			if child is CollisionShape3D:
				child.visible = true
	print("Carrot reappeared and enabled at: ", global_position)
