# EnemyBase.gd
extends CharacterBody3D

class_name EnemyBase

# Exportable properties for customization
@export var health: float = 40.0  # Matches log (previously 3.0, now 40.0 for Ghost)
@export var speed: float = 2.0
@export var damage: float = 1.0  # Damage dealt to player per attack
@export var enemy_name: String = "Enemy"
@export var model_scene: PackedScene  # Optional model to be assigned in the editor
@export var attack_range: float = 1.0  # Default reduced attack range
@export var attack_cooldown: float = 1.0  # Cooldown between attacks in seconds
@export var ghost_attack_range: float = 1.0  # Custom range for Ghost, defaults to attack_range
@export var skeleton_attack_range: float = 1.0  # Custom range for Skeleton, defaults to attack_range
@export var coin_drop_chance: float = 0.5  # 50% chance to drop a coin
@export var coin_value: int = 1  # Default coin value for new enemies, adjustable in Inspector
@export var exp_drop_value: int = 1  # Default experience value for new enemies, adjustable in Inspector

# Health bar customization
@export var health_bar_height: float = 1.0  # Height above the enemy (default matches EnemyBase.gd)
@export var health_bar_pixel_size: float = 0.00605  # Pixel size (default matches EnemyBase.gd)
@export var health_bar_scale: Vector3 = Vector3(2.42, 1.5, 1.0)  # Scale (default matches EnemyBase.gd)

# Coin and jewel models
var coin_bronze_model: PackedScene = preload("res://models/PlatformerModels/coin-bronze.glb")  # 1–4 currency
var coin_silver_model: PackedScene = preload("res://models/PlatformerModels/coin-silver.glb")  # 5–9 currency
var coin_gold_model: PackedScene = preload("res://models/PlatformerModels/coin-gold.glb")     # 10+ currency
var jewel_model: PackedScene = preload("res://models/PlatformerModels/jewel.glb")            # Experience jewel

# Internal references
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var player = null
var health_bar_container: Node3D
var health_bar: Sprite3D
var health_background: Sprite3D
var animation_player: AnimationPlayer
var max_health: float  # Track the enemy's maximum health
var is_hit_animation_playing: bool = false  # Track if hit animation is playing
var can_attack: bool = true  # Track attack cooldown
var attack_area: Area3D  # Area for detecting player proximity
var current_attack_range: float  # Dynamic range based on enemy type
var coin_model: PackedScene  # Model to use for the coin, set based on coin_value
var exp_model: PackedScene  # Model to use for the experience jewel
var has_dropped_coin: bool = false  # Flag to prevent multiple coin drops
var has_dropped_exp: bool = false  # Flag to prevent multiple exp drops

func _ready():
	name = enemy_name + "_" + str(randi())
	add_to_group("enemies")
	collision_layer = 2  # Layer 2 for enemies
	collision_mask = 3   # Detect layer 1 (terrain) and layer 2 (other enemies)
	
	# Store the initial health as max_health
	max_health = health
	
	# Set current attack range based on enemy type
	current_attack_range = attack_range
	if enemy_name.to_lower() == "ghost":
		current_attack_range = ghost_attack_range if ghost_attack_range != 1.0 else attack_range
		exp_drop_value = 1  # Ghost drops 1 experience
	elif enemy_name.to_lower() == "skeleton":
		current_attack_range = skeleton_attack_range if skeleton_attack_range != 1.0 else attack_range
		exp_drop_value = 4  # Skeleton drops 4 experience
	
	# Set coin model based on coin_value
	if coin_value >= 10:
		coin_model = coin_gold_model
	elif coin_value >= 5:
		coin_model = coin_silver_model
	else:
		coin_model = coin_bronze_model  # For 1–4 currency
	
	# Set exp model (always jewel.glb)
	exp_model = jewel_model
	
	# Find the AnimationPlayer using find_child()
	animation_player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not animation_player:
		print("Error: AnimationPlayer not found for enemy ", name)
		return
	
	# Find the player
	player = get_node_or_null("/root/Level/Player")
	
	setup_health_bar()
	setup_attack_area()

func setup_health_bar():
	health_bar_container = Node3D.new()
	health_bar_container.transform.origin = Vector3(0, health_bar_height, 0)  # Use configurable height
	add_child(health_bar_container)

	var black_image = Image.create(64, 8, false, Image.FORMAT_RGBA8)
	black_image.fill(Color(0, 0, 0, 0.7))
	var black_texture = ImageTexture.create_from_image(black_image)
	health_background = Sprite3D.new()
	health_background.texture = black_texture
	health_background.pixel_size = health_bar_pixel_size  # Use configurable pixel size
	health_background.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	health_background.scale = health_bar_scale  # Use configurable scale
	health_bar_container.add_child(health_background)
	health_background.transform.origin = Vector3(0, 0, -0.2)

	var red_image = Image.create(64, 8, false, Image.FORMAT_RGBA8)
	red_image.fill(Color.RED)
	var red_texture = ImageTexture.create_from_image(red_image)
	health_bar = Sprite3D.new()
	health_bar.texture = red_texture
	health_bar.pixel_size = health_bar_pixel_size  # Use configurable pixel size
	health_bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	health_bar.scale = health_bar_scale  # Use configurable scale
	health_bar_container.add_child(health_bar)
	health_bar.transform.origin = Vector3(0, 0, -0.2)

	update_health_bar()

func setup_attack_area():
	attack_area = Area3D.new()
	var collision_shape = CollisionShape3D.new()
	var sphere_shape = SphereShape3D.new()
	sphere_shape.radius = current_attack_range  # Exact match to current_attack_range
	collision_shape.shape = sphere_shape
	attack_area.add_child(collision_shape)
	add_child(attack_area)
	attack_area.collision_layer = 2  # Match enemy's layer
	attack_area.collision_mask = 1  # Detect player (layer 1)

func update_health_bar():
	if health_bar and health_background:
		var health_percentage = clamp(health / max_health, 0, 1)
		health_bar.scale.x = health_bar_scale.x * health_percentage  # Scale X based on health percentage
		health_bar.visible = health > 0
		health_background.visible = health > 0

func _physics_process(delta):
	# Only allow enemy actions during the PLAYING state
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if player and is_instance_valid(player):
		var direction = (player.global_position - global_position).normalized()
		direction.y = 0
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		
		# Force the enemy to face the player
		look_at(player.global_position, Vector3.UP)
		rotate_object_local(Vector3(0, 1, 0), PI)
		
		# Play walk animation if not playing hit animation or attacking
		if not is_hit_animation_playing and not animation_player.is_playing() and animation_player.current_animation != "attack-melee-right":
			play_animation("walk")
		
		# Handle attack cooldown
		if can_attack and global_position.distance_to(player.global_position) <= current_attack_range:
			attack()
	else:
		velocity.x = 0
		velocity.z = 0
		stop_animation()

	move_and_slide()
	update_health_bar()

func play_animation(animation_name: String):
	if animation_player and animation_player.has_animation(animation_name):
		if animation_player.current_animation != animation_name or not animation_player.is_playing():
			animation_player.play(animation_name, -1, 1.0, false)  # Ensure looping by default

func stop_animation():
	if animation_player and animation_player.is_playing():
		animation_player.stop()

func _on_area_3d_body_entered(body):
	if not is_instance_valid(self):
		return
	if body and is_instance_valid(body) and body == self and player and player.is_attacking:
		var damage_to_take = 1.0  # Default damage if no attack-specific damage is found
		# Try to get damage from the player's current attack
		if player.has_node("AttackManager"):
			var attack_manager = player.get_node("AttackManager")
			if attack_manager.current_attack:
				damage_to_take = attack_manager.current_attack.damage * (1.0 + PlayerStats.damage_bonus)
		print("take_damage called for ", name, " with damage: ", damage_to_take, " has_dropped_coin: ", has_dropped_coin)  # Debug
		take_damage(damage_to_take)

func take_damage(amount: float):
	var new_health = health - amount
	print("Enemy ", name, " took damage! Health before: ", health, ", Damage: ", amount, ", New Health: ", new_health, " has_dropped_coin: ", has_dropped_coin)
	# Debug: Log the source of the damage
	var stack = get_stack()
	if stack.size() > 1:
		var caller = stack[1]
		print("Damage source: ", caller.function, " in ", caller.source, " at line ", caller.line)
	GameState.emit_signal("enemy_damaged", amount, global_position)
	update_health_bar()
	
	if new_health <= 0 and not has_dropped_coin and not has_dropped_exp:
		# Handle death with animation if available
		if animation_player and animation_player.has_animation("die"):
			is_hit_animation_playing = true
			animation_player.play("die")
			await animation_player.animation_finished

		# Increment kill count in GameState based on enemy type
		var enemy_type = name.split("_")[0].to_lower() # e.g., "Ghost_123" -> "ghost"
		if enemy_type == "ghost":
			GameState.ghost_kills_this_run += 1
			print("Incremented ghost kills: ", GameState.ghost_kills_this_run)
		elif enemy_type == "skeleton":
			GameState.skeleton_kills_this_run += 1
			print("Incremented skeleton kills: ", GameState.skeleton_kills_this_run)

		# Drop a coin if the random chance succeeds (only once per death)
		if randf() <= coin_drop_chance:
			if coin_model:
				# Delay the coin drop by 0.1 seconds with offset
				await get_tree().create_timer(0.1).timeout
				var coin = coin_model.instantiate()
				coin.set_script(load("res://Coin.gd"))
				coin.coin_value = coin_value
				get_tree().current_scene.add_child(coin)
				coin.global_position = global_position + Vector3(0.5, 0.5, 0)  # Offset to the right
				print("Dropped a coin at: ", coin.global_position, " with value: ", coin_value)
				has_dropped_coin = true  # Prevent further coin drops

		# Drop an experience jewel with 100% chance (only once per death)
		if exp_model:
			# Delay the jewel drop by 0.1 seconds with offset
			await get_tree().create_timer(0.1).timeout
			var jewel = exp_model.instantiate()
			jewel.set_script(load("res://Jewel.gd"))  # Use Jewel.gd instead of Coin.gd
			jewel.exp_value = exp_drop_value  # Set experience value
			get_tree().current_scene.add_child(jewel)
			jewel.global_position = global_position + Vector3(-0.5, 0.5, 0)  # Offset to the left
			print("Dropped a jewel at: ", jewel.global_position, " with value: ", exp_drop_value)
			has_dropped_exp = true  # Prevent further jewel drops

		# Notify quest system
		Quests.enemy_killed(enemy_type)
		
		queue_free()
	else:
		if player and is_instance_valid(player):
			var pushback_direction = (player.global_position - global_position).normalized()
			pushback_direction.y = 0
			var pushback_distance = 0.3
			var pushback_duration = 0.1
			var target_position = global_position + pushback_direction * pushback_distance
			
			var pushback_tween = create_tween()
			pushback_tween.tween_property(self, "global_position", target_position, pushback_duration)
	
	health = new_health

func attack():
	if animation_player and animation_player.has_animation("attack-melee-right"):
		can_attack = false
		is_hit_animation_playing = true
		animation_player.play("attack-melee-right")
		await animation_player.animation_finished
		is_hit_animation_playing = false
		# Deal damage to player if within range
		if player and is_instance_valid(player) and global_position.distance_to(player.global_position) <= current_attack_range:
			player.take_damage(damage)  # Using Player.gd's take_damage method
		# Reset cooldown
		await get_tree().create_timer(attack_cooldown).timeout
		can_attack = true
