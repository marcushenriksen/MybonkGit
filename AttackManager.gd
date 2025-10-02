# AttackManager.gd
extends Node

# Reference to the player
var player: CharacterBody3D = null

# List of available attacks
var attacks: Array[Attack] = []

# Currently active attack (will be randomly selected at start)
var current_attack: Attack = null

# Reference to the animation player (for playing attack animations)
var animation_player: AnimationPlayer = null

# Timer for attack cooldown
var attack_timers: Dictionary = {}  # Maps Attack to its remaining cooldown

func _ready():
	player = get_parent()
	if not player or not player.is_in_group("player"):
		print("Error: AttackManager must be a child of the player node")
		set_process(false)
		return
	
	# Get the animation player
	animation_player = player.get_node("character-soldier/AnimationPlayer")
	if not animation_player:
		print("Error: AnimationPlayer not found in player")
	
	# Add the available attacks based on GameState.unlocked_attacks
	if GameState.unlocked_attacks["MeleeAttack"]:
		var melee_attack = MeleeAttack.new()
		melee_attack.player = player
		melee_attack.animation_player = animation_player
		attacks.append(melee_attack)
		attack_timers[melee_attack] = 0.0
	
	if GameState.unlocked_attacks["SpearThrow"]:
		var spear_throw = SpearThrow.new()
		spear_throw.player = player
		spear_throw.animation_player = animation_player
		attacks.append(spear_throw)
		attack_timers[spear_throw] = 0.0
	
	if GameState.unlocked_attacks["SpikesAttack"]:
		var spikes_attack = SpikesAttack.new()
		spikes_attack.player = player
		spikes_attack.animation_player = animation_player
		attacks.append(spikes_attack)
		attack_timers[spikes_attack] = 0.0

	# Start with the first unlocked attack (MeleeAttack by default)
	if attacks.size() > 0:
		current_attack = attacks[0]
	else:
		print("Error: No attacks unlocked at start")
	
	print("AttackManager successfully set up with player: ", player.name, " and attacks: ", attacks)
	set_process(true)

func _process(delta):
	if GameState.current_game_mode != GameState.GameMode.PLAYING:
		return
	
	# Update cooldowns and fire attacks independently
	for attack in attacks:
		attack_timers[attack] -= delta
		if attack_timers[attack] <= 0:
			var area_size = PlayerStats.area_size
			attack.execute(area_size)
			var cooldown = attack.cooldown / PlayerStats.attack_speed
			attack_timers[attack] = cooldown
			print("Attack triggered: ", attack.attack_name, ". Cooldown set to: ", cooldown)

func execute_attack():
	if not current_attack:
		print("Error: No attack selected in AttackManager")
		return
	
	# Get the scaled stats from PlayerStats
	var area_size = PlayerStats.area_size
	
	# Delegate the attack execution to the attack
	current_attack.execute(area_size)

func add_unlocked_attack(attack_name: String):
	if (attack_name == "SpearThrow" and not GameState.unlocked_attacks["SpearThrow"]) or \
	   (attack_name == "SpikesAttack" and not GameState.unlocked_attacks["SpikesAttack"]):
		print("Error: Attempted to add ", attack_name, ", but it is not unlocked in GameState")
		return
	
	# Check if the attack is already in the list
	for attack in attacks:
		if attack.attack_name == attack_name:
			print("Attack ", attack_name, " is already in the attack list")
			return
	
	# Add the new attack
	if attack_name == "SpearThrow":
		var spear_throw = SpearThrow.new()
		spear_throw.player = player
		spear_throw.animation_player = animation_player
		attacks.append(spear_throw)
		attack_timers[spear_throw] = 0.0
		print("Added SpearThrow to AttackManager")
	elif attack_name == "SpikesAttack":
		var spikes_attack = SpikesAttack.new()
		spikes_attack.player = player
		spikes_attack.animation_player = animation_player
		attacks.append(spikes_attack)
		attack_timers[spikes_attack] = 0.0
		print("Added SpikesAttack to AttackManager")
