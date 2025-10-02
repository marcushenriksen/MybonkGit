# SpearThrow.gd
extends Attack
class_name SpearThrow

func _init():
	attack_name = "Spear Throw"
	cooldown = 1.0  # 1 attack per second
	damage = 15.0  # Default damage, scaled by player stats
	hitbox_size = Vector3(0.5, 0.5, 0.5)  # Small hitbox for the spear
	effect_position = Vector3(0, 0.5, 1.0)  # Starting position in front of player
	effect_scale = Vector2(1.0, 1.0)

# Default maximum range for targeting enemies, scaled by area_size and attack_range
var max_range: float = 10.0
# Speed of the spear
var spear_speed: float = 10.0
# Store active spear effects to prevent artifacting
var active_effects: Array[Node] = []

func execute(area_size: float):
	# Fire multiple spears based on PlayerStats.projectile_count
	for i in range(PlayerStats.projectile_count):
		# Find the nearest enemy within range (scaled by area_size and attack_range)
		var scaled_max_range = max_range * area_size * PlayerStats.attack_range
		var target = find_nearest_enemy(scaled_max_range)
		if not target or not is_instance_valid(target):
			continue  # No valid target found, skip this projectile

		# Create the spear hitbox
		var spear_hitbox = Area3D.new()
		var collision_shape = CollisionShape3D.new()
		collision_shape.name = "CollisionShape3D"
		var sphere_shape = SphereShape3D.new()
		sphere_shape.radius = 0.5 * area_size  # Scale hitbox with area_size
		collision_shape.shape = sphere_shape
		spear_hitbox.add_child(collision_shape)
		spear_hitbox.collision_layer = 1
		spear_hitbox.collision_mask = 2
		# Calculate damage additively: base damage + (base damage * damage_bonus)
		var scaled_damage = damage + (damage * PlayerStats.damage_bonus)
		spear_hitbox.connect("body_entered", Callable(self, "_on_hitbox_body_entered").bind(scaled_damage, spear_hitbox, "SpearEffect_" + str(i)))
		player.add_child(spear_hitbox)
		# Offset each spear slightly to avoid overlap
		var offset = Vector3(i * 0.2, 0, 0)  # Small horizontal offset for multiple spears
		spear_hitbox.global_position = player.global_position + effect_position + offset

		# Create the spear visual using the weapon-spear.glb model
		var spear_effect = load("res://models/ArenaModels/weapon-spear.glb").instantiate()
		spear_effect.name = "SpearEffect_" + str(i)
		# Scale the spear model
		spear_effect.scale = Vector3(1.0 * area_size, 1.0 * area_size, 1.0 * area_size)
		player.add_child(spear_effect)
		spear_effect.global_position = spear_hitbox.global_position
		active_effects.append(spear_effect)

		# Calculate the target position at the top of the enemy's hitbox
		var target_position = target.global_position
		var collision_shape_target = target.get_node_or_null("CollisionShape3D")
		if collision_shape_target and collision_shape_target.shape is SphereShape3D:
			var sphere_shape_target = collision_shape_target.shape as SphereShape3D
			target_position.y += sphere_shape_target.radius  # Aim at the top of the sphere
		elif collision_shape_target and collision_shape_target.shape is CapsuleShape3D:
			var capsule_shape = collision_shape_target.shape as CapsuleShape3D
			target_position.y += capsule_shape.height / 2  # Aim at the top of the capsule

		# Animate the spear toward the target
		var flight_duration = 2.0  # Maximum flight time before disappearing
		var elapsed_time = 0.0
		while elapsed_time < flight_duration:
			if not is_instance_valid(spear_hitbox) or not is_instance_valid(spear_effect):
				break  # Spear hit something or was destroyed

			if not target or not is_instance_valid(target):
				break  # Target is no longer valid

			# Calculate direction to the target (top of hitbox)
			var direction = (target_position - spear_hitbox.global_position).normalized()
			# Move the spear toward the target
			var velocity = direction * spear_speed
			spear_hitbox.global_position += velocity * player.get_process_delta_time()
			spear_effect.global_position = spear_hitbox.global_position

			# Adjust spear rotation to face the target with the tip forward
			spear_effect.look_at(target_position, Vector3.UP)
			spear_effect.rotate_object_local(Vector3(1, 0, 0), deg_to_rad(-90))

			elapsed_time += player.get_process_delta_time()
			await player.get_tree().create_timer(player.get_process_delta_time()).timeout

		# Clean up if the spear didn't hit anything
		if is_instance_valid(spear_hitbox):
			spear_hitbox.queue_free()
		if is_instance_valid(spear_effect) and spear_effect in active_effects:
			spear_effect.queue_free()
			active_effects.erase(spear_effect)

func find_nearest_enemy(scaled_max_range: float) -> Node:
	var enemies = player.get_tree().get_nodes_in_group("enemies")
	var nearest_enemy: Node = null
	var nearest_distance: float = scaled_max_range

	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		var distance = player.global_position.distance_to(enemy.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_enemy = enemy

	return nearest_enemy

func _on_hitbox_body_entered(body: Node, attack_damage: float, spear_hitbox: Area3D, effect_name: String):
	if body.is_in_group("enemies"):
		body.take_damage(attack_damage)
		print("Spear hit enemy: ", body.name, " with damage: ", attack_damage)
		# Destroy the spear on first hit
		if is_instance_valid(spear_hitbox):
			var spear_effect = spear_hitbox.get_parent().get_node_or_null(effect_name)
			if spear_effect and is_instance_valid(spear_effect) and spear_effect in active_effects:
				spear_effect.queue_free()
				active_effects.erase(spear_effect)
			spear_hitbox.queue_free()
