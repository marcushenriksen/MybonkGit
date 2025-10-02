# SpikesAttack.gd
extends Attack
class_name SpikesAttack

# Aura properties
var aura_base_size: float = 2.0  # Base size of the aura (matches desired hitbox size)
var default_model_size: float = 0.5  # Estimated default size of trap-spikes.glb in x-z plane
var aura_hitbox: Area3D  # The hitbox for the aura
var spikes_model: Node  # Visual model for the spikes (trap-spikes.glb)
var spikes_animation_player: AnimationPlayer  # Animation player for the spikes model
var enemies_in_aura: Dictionary = {}  # Tracks enemies and their cooldowns

# Preload the spikes model
var spikes_model_scene = preload("res://models/PlatformerModels/trap-spikes.glb")

# Delay between each burst instance (e.g., 0.1 seconds)
var burst_delay: float = 0.1

func _init():
	attack_name = "Spikes Attack"
	cooldown = 1.0  # Damage tick every 1 second by default
	damage = 5.0  # Base damage, scaled by player stats
	hitbox_size = Vector3(aura_base_size, 0.5, aura_base_size)  # Box hitbox
	effect_position = Vector3(0, 0.0, 0)  # Flush with the ground
	effect_scale = Vector2(1.0, 1.0)

func execute(area_size: float) -> void:
	# Debug print to check area_size
	print("Executing Spikes Attack with area_size: ", area_size)
	# Debug print to check PlayerStats.area_size
	print("PlayerStats.area_size: ", PlayerStats.area_size)
	
	# If the aura hitbox doesn't exist, create it
	if not aura_hitbox or not is_instance_valid(aura_hitbox):
		_create_aura(area_size)
	
	# Update the aura's position to follow the player
	if is_instance_valid(aura_hitbox) and aura_hitbox.is_inside_tree():
		aura_hitbox.global_position = player.global_position + effect_position
		# Scale the aura's size with area_size
		var scaled_size = aura_base_size * area_size
		var collision_shape = aura_hitbox.get_node("CollisionShape3D")
		if collision_shape and collision_shape.shape is BoxShape3D:
			collision_shape.shape.extents = Vector3(scaled_size / 2.0, 0.25, scaled_size / 2.0)  # Extents are half the size
		
		# Update the visual model
		if is_instance_valid(spikes_model) and spikes_model.is_inside_tree():
			spikes_model.global_position = player.global_position + effect_position
			# Scale the model to match the hitbox size
			var model_scale = scaled_size / default_model_size  # Adjust for default model size
			spikes_model.scale = Vector3(model_scale, model_scale, model_scale)

	# Fire multiple bursts based on PlayerStats.projectile_count
	var scaled_cooldown = cooldown / PlayerStats.attack_speed
	var burst_count = PlayerStats.projectile_count
	for i in range(burst_count):
		# Process damage for enemies in the aura
		_process_aura(area_size)

		# Play the animation
		if spikes_animation_player and spikes_animation_player.has_animation("show-hide"):
			spikes_animation_player.stop()  # Stop any current animation to ensure replay
			spikes_animation_player.play("show-hide")
			print("Playing 'show-hide' animation for Spikes Attack (burst ", i + 1, "/", burst_count, ")")
		else:
			print("Error: AnimationPlayer or 'show-hide' animation not found for Spikes Attack")

		# Wait for the burst delay between instances (except for the last one)
		if i < burst_count - 1:
			await player.get_tree().create_timer(burst_delay).timeout

func _create_aura(area_size: float) -> void:
	# Create the aura hitbox
	aura_hitbox = Area3D.new()
	var collision_shape = CollisionShape3D.new()
	collision_shape.name = "CollisionShape3D"
	var box_shape = BoxShape3D.new()
	var scaled_size = aura_base_size * area_size
	box_shape.extents = Vector3(scaled_size / 2.0, 0.25, scaled_size / 2.0)  # Extents are half the size (e.g., 1.2x0.25x1.2 with area_size = 1.2)
	collision_shape.shape = box_shape
	aura_hitbox.add_child(collision_shape)
	aura_hitbox.collision_layer = 1  # Player attacks
	aura_hitbox.collision_mask = 2  # Enemies
	player.add_child(aura_hitbox)
	# Set position after adding to the scene tree
	aura_hitbox.global_position = player.global_position + effect_position

	# Connect signals to detect enemies entering/exiting the aura
	aura_hitbox.connect("body_entered", Callable(self, "_on_aura_body_entered"))
	aura_hitbox.connect("body_exited", Callable(self, "_on_aura_body_exited"))

	# Create the visual model for the spikes
	spikes_model = spikes_model_scene.instantiate()
	# Scale the model to match the hitbox size
	var model_scale = scaled_size / default_model_size  # Adjust for default model size
	spikes_model.scale = Vector3(model_scale, model_scale, model_scale)
	player.add_child(spikes_model)
	# Set position after adding to the scene tree
	spikes_model.global_position = player.global_position + effect_position

	# Debug: Print the node hierarchy to confirm structure
	print("Spikes model children:")
	for child in spikes_model.get_children():
		print("- ", child.name, " (type: ", child.get_class(), ")")

	# Move the trap-spikes MeshInstance3D down to hide the base platform below the ground
	var trap_spikes_child = spikes_model.get_node_or_null("trap-spikes")
	if trap_spikes_child and trap_spikes_child is MeshInstance3D:
		# Move the model down by 0.3 units (adjust as needed)
		trap_spikes_child.position.y -= 0.11
		print("Moved 'trap-spikes' child down by 0.3 units to hide base platform")
	else:
		print("Error: 'trap-spikes' MeshInstance3D child not found")

	# Find the AnimationPlayer in the spikes model
	spikes_animation_player = spikes_model.get_node("AnimationPlayer")
	if spikes_animation_player:
		# Debug: Print available animations
		var animation_list = spikes_animation_player.get_animation_list()
		print("Available animations in trap-spikes.glb AnimationPlayer: ", animation_list)
		if spikes_animation_player.has_animation("show-hide"):
			# Play the animation initially to ensure spikes are visible
			spikes_animation_player.play("show-hide")
			print("Initial 'show-hide' animation played for Spikes Attack")
		else:
			print("Error: 'show-hide' animation not found in trap-spikes.glb")
	else:
		print("Error: AnimationPlayer not found in trap-spikes.glb")

	# Debug prints to confirm aura creation
	print("Created spikes_model: ", spikes_model)
	print("Spikes model in tree: ", spikes_model.is_inside_tree())
	print("Spikes model position: ", spikes_model.global_position)
	print("Spikes model scale: ", spikes_model.scale)
	print("Player position: ", player.global_position)
	# Get the current camera using the player's viewport
	var camera = player.get_viewport().get_camera_3d()
	if camera:
		print("Camera position: ", camera.global_position)
		print("Camera near clip plane: ", camera.near)
		print("Camera far clip plane: ", camera.far)
		print("Camera field of view: ", camera.fov)
	else:
		print("No camera found in viewport")
	print("Scaled size: ", scaled_size)

func _on_aura_body_entered(body: Node) -> void:
	if body.is_in_group("enemies"):
		# Add the enemy to the tracking dictionary if not already present
		if not enemies_in_aura.has(body):
			# Set the cooldown timer to 0 so the enemy takes damage immediately
			enemies_in_aura[body] = 0.0

func _on_aura_body_exited(body: Node) -> void:
	if body.is_in_group("enemies"):
		# Remove the enemy from tracking when it leaves the aura
		if enemies_in_aura.has(body):
			enemies_in_aura.erase(body)

func _process_aura(area_size: float) -> void:
	# Calculate damage with player stats
	var scaled_damage = damage + (damage * PlayerStats.damage_bonus)
	
	# Deal damage to all enemies in the aura immediately (no cooldown within the burst)
	for enemy in enemies_in_aura.keys():
		if not is_instance_valid(enemy):
			continue
		
		# Deal damage to the enemy
		enemy.take_damage(scaled_damage)
		# Apply knockback
		var direction = (enemy.global_position - player.global_position).normalized()
		enemy.velocity += direction * 2.0  # Apply knockback
		print("Spikes Attack hit enemy: ", enemy.name, " with damage: ", scaled_damage)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		# Clean up the aura hitbox and model when the attack is destroyed
		if aura_hitbox and is_instance_valid(aura_hitbox):
			aura_hitbox.queue_free()
		if spikes_model and is_instance_valid(spikes_model):
			spikes_model.queue_free()
