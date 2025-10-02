# Player.gd
extends CharacterBody3D

# Reference to AttackManager
@onready var attack_manager = $AttackManager if has_node("AttackManager") else null

var speed = 5.0
var jump_velocity = 4.5
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var mouse_sensitivity = 0.1
var is_attacking = false
var is_jumping = false
var is_moving = false
var is_picking_up = false
var fall_timer = 0.0
var fall_delay = 0.6
var terrain_bounds: AABB
const border_thickness = 0.11
const MIN_CAMERA_DISTANCE = 1.0
const CAMERA_SMOOTH_SPEED = 50.0
const COLLISION_BUFFER = 0.2

# Stats (local copies, synced with PlayerStats)
var local_max_health: float
var current_health: float

# Health regeneration timer (programmatic)
var regen_timer: float = 0.0
const REGEN_INTERVAL: float = 1.0  # Regenerate every 1 second

# Camera reference (instantiated dynamically)
var camera: Camera3D = null
@onready var animation_player = $"character-soldier/AnimationPlayer"
var raycast = null

# Camera offset variables
var camera_offset = Vector3(1.0, 2.25, -4.5)
var camera_rotation = Vector2(0, 15)
var current_camera_pos = Vector3()
var target_camera_pos = Vector3()

# Pause menu reference
var pause_menu = null

func _ready():
	print("GameState loaded: ", GameState)
	print("PlayerStats loaded: ", PlayerStats)
	print("Player _ready() - Before sync: Max Health = ", PlayerStats.max_health, ", Current Health = ", PlayerStats.current_health)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	get_viewport().debug_draw = Viewport.DEBUG_DRAW_DISABLED
	add_to_group("player")
	
	# Instantiate the camera dynamically
	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	# Add the camera to the scene root (or a camera manager if you have one)
	get_tree().root.add_child(camera)
	camera.make_current()  # Set as the current camera
	print("Camera instantiated and set as current: ", camera.name)

	if not has_node("CameraRayCast"):
		raycast = RayCast3D.new()
		raycast.name = "CameraRayCast"
		raycast.enabled = true
		raycast.collision_mask = 1
		add_child(raycast)
	else:
		raycast = get_node("CameraRayCast")
		raycast.enabled = true
		raycast.collision_mask = 1

	collision_layer = 1
	collision_mask = 3

	# Ensure AttackManager is added if not present
	if not attack_manager:
		var manager = load("res://AttackManager.gd").new()
		add_child(manager)
		manager.name = "AttackManager"
		attack_manager = manager
		# Ensure the AttackManager is fully initialized before it starts processing
		attack_manager.owner = self  # Set the owner to ensure proper initialization
		print("AttackManager added dynamically to Player")
	else:
		# If AttackManager is present, ensure it's properly set up
		if attack_manager.get_script() != load("res://AttackManager.gd"):
			attack_manager.set_script(load("res://AttackManager.gd"))
			print("AttackManager script reattached")
		if attack_manager.get_parent() != self:
			attack_manager.reparent(self, true)
			print("AttackManager reparented to Player")

	current_camera_pos = global_position + camera_offset
	target_camera_pos = global_position + camera_offset

	# Defer the sync to ensure it happens after MainMenu.gd's reset
	call_deferred("sync_stats_with_player_stats")

func sync_stats_with_player_stats():
	local_max_health = PlayerStats.max_health
	current_health = PlayerStats.current_health
	GameState.update_health(current_health)
	print("Stats synced: Max Health = ", local_max_health, ", Current Health = ", current_health)

func _physics_process(delta):
	if get_viewport().debug_draw != Viewport.DEBUG_DRAW_DISABLED:
		get_viewport().debug_draw = Viewport.DEBUG_DRAW_DISABLED

	# Only allow player actions during the PLAYING state
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		return

	# Handle health regeneration
	regen_timer += delta
	if regen_timer >= REGEN_INTERVAL:
		regenerate_health(PlayerStats.regen_rate)
		regen_timer -= REGEN_INTERVAL  # Reset the timer, keeping any overflow

	# Handle gravity and jumping
	if not is_on_floor():
		velocity.y -= gravity * delta
		is_jumping = true
		fall_timer += delta
	else:
		is_jumping = false
		fall_timer = 0.0

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity
		if animation_player and animation_player.has_animation("jump"):
			animation_player.play("jump")

	# Movement
	var input_dir = Vector3.ZERO
	input_dir.x = Input.get_axis("ui_left", "ui_right")
	input_dir.z = Input.get_axis("ui_up", "ui_down")
	input_dir = input_dir.normalized()

	if input_dir:
		is_moving = true
		# Get the camera's basis and project it onto the XZ plane (ignore pitch)
		var cam_basis = camera.global_transform.basis
		# Extract the camera's Y rotation (yaw) by projecting the basis onto the XZ plane
		var cam_forward = cam_basis.z
		cam_forward.y = 0  # Ignore the Y component (pitch)
		cam_forward = cam_forward.normalized()
		var cam_right = cam_basis.x
		cam_right.y = 0  # Ignore the Y component (pitch)
		cam_right = cam_right.normalized()
		# Calculate the movement direction in the XZ plane
		var direction = (cam_right * input_dir.x + cam_forward * input_dir.z).normalized()
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		# Rotate the player to face the movement direction, keeping X and Z rotations at 0
		look_at(global_position - direction, Vector3.UP)
		# Ensure the player's X and Z rotations are 0 (keep only Y rotation)
		rotation = Vector3(0, rotation.y, 0)
	else:
		is_moving = false
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	# Animations
	if animation_player.is_playing() and animation_player.current_animation == "pick-up":
		pass
	elif is_jumping and fall_timer > fall_delay:
		if animation_player and animation_player.has_animation("fall"):
			animation_player.play("fall")
	else:
		if is_attacking:
			pass
		elif is_picking_up:
			pass
		elif input_dir and not is_attacking and not is_picking_up:
			if animation_player and animation_player.has_animation("walk"):
				animation_player.play("walk")
		elif animation_player and animation_player.has_animation("idle") and not is_jumping and not is_attacking and not is_picking_up:
			animation_player.play("idle", -1, 0.5)

	move_and_slide()

	# Collision handling
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		if collider and collider.is_in_group("enemies"):
			var normal = collision.get_normal()
			var velocity_along_normal = velocity.dot(normal) * normal
			velocity -= velocity_along_normal
			break

	# Camera handling
	var yaw = deg_to_rad(camera_rotation.x)
	var pitch = deg_to_rad(camera_rotation.y)

	var offset = Vector3()
	offset.x = camera_offset.x * cos(yaw) + camera_offset.z * sin(yaw)
	offset.y = camera_offset.y + sin(pitch) * camera_offset.length()
	offset.z = -camera_offset.x * sin(yaw) + camera_offset.z * cos(yaw)

	target_camera_pos = global_position + offset

	if raycast and terrain_bounds:
		raycast.global_transform.origin = global_position
		raycast.target_position = offset.normalized() * camera_offset.length()
		raycast.force_raycast_update()

		if raycast.is_colliding():
			var collision_point = raycast.get_collision_point()
			var distance_to_collision = global_position.distance_to(collision_point)
			if distance_to_collision < camera_offset.length():
				var new_distance = max(distance_to_collision - COLLISION_BUFFER, MIN_CAMERA_DISTANCE)
				target_camera_pos = global_position + offset.normalized() * new_distance

		var min_x = terrain_bounds.position.x + border_thickness
		var max_x = terrain_bounds.position.x + terrain_bounds.size.x - border_thickness
		var min_z = terrain_bounds.position.z + border_thickness
		var max_z = terrain_bounds.position.z + terrain_bounds.size.z - border_thickness
		target_camera_pos.x = clamp(target_camera_pos.x, min_x, max_x)
		target_camera_pos.z = clamp(target_camera_pos.z, min_z, max_z)
		target_camera_pos.y = clamp(target_camera_pos.y, 0.0, global_position.y + 10.0)

	current_camera_pos = current_camera_pos.lerp(target_camera_pos, CAMERA_SMOOTH_SPEED * delta)
	camera.global_position = current_camera_pos

	var look_target = global_position + Vector3(0, 1.0, 0)
	camera.look_at(look_target, Vector3.UP)

func _input(event):
	if event is InputEventMouseMotion:
		camera_rotation.x -= event.relative.x * mouse_sensitivity
		camera_rotation.y = clamp(camera_rotation.y + event.relative.y * mouse_sensitivity, -89, 89)

func _unhandled_input(event):
	# Handle pause input
	if event.is_action_pressed("ui_cancel"):  # "ui_cancel" is mapped to the Escape key by default
		if GameState.current_game_mode == GameState.GameMode.PLAYING:
			# Pause the game
			GameState.current_game_mode = GameState.GameMode.PAUSED
			pause_menu = load("res://PauseMenu.gd").new()
			get_tree().root.add_child(pause_menu)
		elif GameState.current_game_mode == GameState.GameMode.PAUSED:
			# Resume the game (if the pause menu is already open, pressing Escape again resumes)
			if pause_menu:
				pause_menu._on_continue_button_pressed()

	# Handle debug damage input
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		return

	if event.is_action_pressed("ui_end"):
		take_damage(100)
		print("Taking damage - Health: ", current_health, " Health bar updated via GameState")

func take_damage(amount):
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		return

	if PlayerStats.take_damage(amount):
		current_health = 0
		# Immediately set the game mode to GAME_OVER to stop gameplay
		GameState.current_game_mode = GameState.GameMode.GAME_OVER
		# Emit signal for FCT
		GameState.emit_signal("player_damaged", amount, global_position)
		if animation_player and animation_player.has_animation("die"):
			animation_player.play("die")
			await animation_player.animation_finished
		show_death_popup()
	else:
		current_health = PlayerStats.current_health
		# Emit signal for FCT
		GameState.emit_signal("player_damaged", amount, global_position)
	sync_stats_with_player_stats()

func show_death_popup():
	var death_popup = load("res://DeathPopup.gd").new(GameState.coins_collected_this_run)
	get_tree().root.add_child(death_popup)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func regenerate_health(amount):
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		return

	PlayerStats.heal(amount)
	current_health = PlayerStats.current_health
	sync_stats_with_player_stats()
	print("Regenerated ", amount, " health. Current Health: ", current_health, " Health bar updated via GameState")

func _notification(what):
	if what == NOTIFICATION_PREDELETE:
		if camera and camera.is_inside_tree():
			camera.queue_free()
			print("Camera removed on player deletion")
