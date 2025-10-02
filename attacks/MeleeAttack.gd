# MeleeAttack.gd
extends Attack
class_name MeleeAttack

func _init():
	attack_name = "Melee Attack"
	cooldown = 1.0
	damage = 10.0  # Default damage, scaled by player stats
	hitbox_size = Vector3(3.0, 4.0, 3.0)
	effect_position = Vector3(0, 1.0, 0)  # Raise to 1.0 unit above ground
	effect_scale = Vector2(3.0, 3.0)

# Store active swoosh effects to support multiple in the future
var active_effects: Array[MeshInstance3D] = []

func execute(area_size: float):
	# Fire multiple swoosh effects based on PlayerStats.projectile_count
	for i in range(PlayerStats.projectile_count):
		# Create the hitbox
		var hitbox = Area3D.new()
		var collision_shape = CollisionShape3D.new()
		collision_shape.name = "CollisionShape3D"
		var sphere_shape = SphereShape3D.new()
		sphere_shape.radius = 3.0 * area_size
		collision_shape.shape = sphere_shape
		hitbox.add_child(collision_shape)
		hitbox.collision_layer = 1
		hitbox.collision_mask = 2
		# Calculate damage additively: base damage + (base damage * damage_bonus)
		var scaled_damage = damage + (damage * PlayerStats.damage_bonus)
		hitbox.connect("body_entered", Callable(self, "_on_hitbox_body_entered").bind(scaled_damage, hitbox, "AttackEffect_" + str(i)))
		player.add_child(hitbox)
		# Offset each hitbox slightly to avoid overlap
		var offset = Vector3(i * 0.2, 0, 0)  # Small horizontal offset for multiple hitboxes
		hitbox.position = Vector3(0, 0, 0) + offset

		# Create the swoosh effect
		var attack_effect = MeshInstance3D.new()
		attack_effect.name = "AttackEffect_" + str(i)
		active_effects.append(attack_effect)
		var plane_mesh = PlaneMesh.new()
		plane_mesh.size = Vector2(2.0, 2.0)
		attack_effect.mesh = plane_mesh
		attack_effect.position = effect_position + offset  # Apply the same offset to the effect
		attack_effect.rotation = Vector3(0, deg_to_rad(-90), 0)
		attack_effect.scale = Vector3(3.0 * area_size, 1.0, 3.0 * area_size)
		var material = ShaderMaterial.new()
		material.shader = load("res://effects/swoosh_shader.gdshader")
		attack_effect.material_override = material
		material.set_shader_parameter("fade", 1.0)
		material.set_shader_parameter("fade_angle", 165.0)
		player.add_child(attack_effect)

		# Animate the swoosh effect
		var fade_tween = player.create_tween()
		fade_tween.tween_method(
			func(value): material.set_shader_parameter("fade_angle", value),
			165.0,
			-165.0,
			0.3
		)

		# Play the attack animation (only once per attack, not per projectile)
		if i == 0 and animation_player and animation_player.has_animation("attack-melee-right"):
			animation_player.play("attack-melee-right")
		
		var scaled_hitbox_size = hitbox_size * area_size
		print("Starting melee attack - Hitbox size: width=", scaled_hitbox_size.x, " height=", scaled_hitbox_size.y, " depth=", scaled_hitbox_size.z)

		# Wait for the animation duration
		await player.get_tree().create_timer(0.3).timeout
		# Clean up only if the hitbox hasn't been freed by _on_hitbox_body_entered
		if is_instance_valid(hitbox):
			hitbox.queue_free()
		if is_instance_valid(attack_effect) and attack_effect in active_effects:
			attack_effect.queue_free()
			active_effects.erase(attack_effect)

func _on_hitbox_body_entered(body: Node, attack_damage: float, hitbox: Area3D, effect_name: String):
	if body.is_in_group("enemies"):
		var direction_to_enemy = (body.global_position - player.global_position).normalized()
		var forward_direction = player.global_transform.basis.z.normalized()
		var angle = acos(forward_direction.dot(direction_to_enemy))
		var angle_degrees = rad_to_deg(angle)
		if angle_degrees <= 165.0:
			body.take_damage(attack_damage)
			print("Melee hit enemy: ", body.name, " with damage: ", attack_damage, " (angle: ", angle_degrees, " degrees)")
		else:
			print("Enemy ", body.name, " not hit - directly behind player (angle: ", angle_degrees, " degrees)")
		# Keep the hitbox active to hit all enemies in range during the attack duration
		# The swoosh effect continues animating and will be cleaned up in execute
