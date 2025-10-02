# PlayerStats.gd
extends Node

# Base stats (persistent)
var base_max_health: float = 100.0
var base_speed: float = 5.0
var base_regen_rate: float = 1.0
var base_defense: float = 0.0
var base_attack_range: float = 1.0
var base_area_size: float = 1.0
var base_pickup_range: float = 2.0
var base_attack_speed: float = 1.0
var base_projectile_count: int = 1  # Default number of projectiles

# Ranks for upgrades (persistent)
var speed_rank: int = 0
var health_capacity_rank: int = 0
var regen_rank: int = 0
var defense_rank: int = 0
var damage_rank: int = 0
var attack_range_rank: int = 0
var area_size_rank: int = 0
var pickup_range_rank: int = 0
var attack_speed_rank: int = 0
var projectile_count_rank: int = 0  # Rank for projectile count upgrades

# Current stats (temporary, not saved)
var max_health: float = 100.0
var current_health: float = 100.0
var speed: float = 5.0
var regen_rate: float = 1.0
var defense: float = 0.0
var damage_bonus: float = 0.0  # Additive bonus to attack damage, replaces damage_multiplier
var attack_range: float = 1.0
var area_size: float = 1.0
var pickup_range: float = 2.0
var attack_speed: float = 1.0
var projectile_count: int = 1  # Current number of projectiles

# Experience and level (temporary, not saved)
var level: int = 1
var experience: int = 0
var exp_to_next_level: int = 10

# Persistent stats
var coins: int = 0

# Reference to SaveLoadManager
var save_load_manager: Node

# Maximum rank for upgrades
const MAX_UPGRADE_RANK: int = 7

func _ready():
	save_load_manager = get_node("/root/SaveLoadManager")
	load_stats()
	update_stats()
	reset_temporary_stats()

func update_stats():
	max_health = base_max_health * (1.0 + health_capacity_rank * 0.1)
	speed = base_speed * (1.0 + speed_rank * 0.1)
	regen_rate = base_regen_rate * (1.0 + regen_rank * 0.1)
	defense = base_defense * (1.0 + defense_rank * 0.1)
	damage_bonus = damage_rank * 0.1  # Each rank adds +10% of the base damage (calculated per attack)
	attack_range = base_attack_range * (1.0 + attack_range_rank * 0.1)
	area_size = base_area_size * (1.0 + area_size_rank * 0.1)
	pickup_range = base_pickup_range * (1.0 + pickup_range_rank * 0.1)
	attack_speed = base_attack_speed * (1.0 + attack_speed_rank * 0.1)
	projectile_count = base_projectile_count + projectile_count_rank  # Each rank adds +1 projectile
	# Use comma-separated arguments instead of string concatenation
	print("Stats updated: Max Health =", max_health, 
		  "Speed =", speed, 
		  "Regen Rate =", regen_rate, 
		  "Defense =", defense, 
		  "Damage Bonus =", damage_bonus, 
		  "Attack Range =", attack_range, 
		  "Area Size =", area_size, 
		  "Pickup Range =", pickup_range, 
		  "Attack Speed =", attack_speed,
		  "Projectile Count =", projectile_count)

func take_damage(amount: float) -> bool:
	var damage_after_defense = amount * (1.0 - defense)
	current_health -= damage_after_defense
	print("Player took ", damage_after_defense, " damage (after ", defense * 100, "% reduction). Health remaining: ", current_health)
	save_load_manager.save_player_stats(self)
	return current_health <= 0

func heal(amount: float):
	current_health = min(current_health + amount, max_health)
	print("Player healed for ", amount, ". Health now: ", current_health)
	save_load_manager.save_player_stats(self)

func add_coins(amount: int):
	coins += amount
	save_load_manager.save_player_stats(self)
	print("Added ", amount, " coins. Total coins: ", coins)

func add_experience(amount: int):
	experience += amount
	print("Added ", amount, " experience. New Level: ", level, " Exp: ", experience, "/", exp_to_next_level)
	while experience >= exp_to_next_level:
		level_up()

func level_up():
	experience -= exp_to_next_level
	level += 1
	exp_to_next_level = level * 10  # Simple scaling for now
	print("Level up! New level: ", level)

func get_stat_rank(stat_name: String) -> int:
	match stat_name.to_lower():
		"speed":
			return speed_rank
		"health_capacity":
			return health_capacity_rank
		"regen":
			return regen_rank
		"defense":
			return defense_rank
		"damage":
			return damage_rank
		"attack_range":
			return attack_range_rank
		"area_size":
			return area_size_rank
		"pickup_range":
			return pickup_range_rank
		"attack_speed":
			return attack_speed_rank
		"projectile_count":
			return projectile_count_rank
		_:
			print("Error: Unknown stat name '", stat_name, "' in get_stat_rank")
			return 0

func get_upgrade_cost(current_rank: int) -> int:
	# Exponential cost: 100 for rank 1, 200 for rank 2, 400 for rank 3, etc.
	return 100 * pow(2, current_rank)

func upgrade_stat(stat_key: String) -> bool:
	var current_rank = get_stat_rank(stat_key)
	if current_rank >= MAX_UPGRADE_RANK:
		print("Cannot upgrade ", stat_key, ": Already at max rank (", MAX_UPGRADE_RANK, ")")
		return false

	var cost = get_upgrade_cost(current_rank)
	print("Attempting to upgrade ", stat_key, " from rank ", current_rank, " to ", current_rank + 1, ". Cost: ", cost)
	if coins < cost:
		print("Cannot upgrade ", stat_key, ": Not enough coins (need ", cost, ", have ", coins, ")")
		return false

	coins -= cost
	match stat_key.to_lower():
		"speed":
			speed_rank += 1
		"health_capacity":
			health_capacity_rank += 1
		"regen":
			regen_rank += 1
		"defense":
			defense_rank += 1
		"damage":
			damage_rank += 1
		"attack_range":
			attack_range_rank += 1
		"area_size":
			area_size_rank += 1
		"pickup_range":
			pickup_range_rank += 1
		"attack_speed":
			attack_speed_rank += 1
		"projectile_count":
			projectile_count_rank += 1
		_:
			print("Error: Unknown stat key '", stat_key, "' in upgrade_stat")
			return false

	update_stats()
	save_load_manager.save_player_stats(self)
	print("Upgraded ", stat_key, " to rank ", get_stat_rank(stat_key), " for ", cost, " coins")
	return true

func refund_stat(stat_key: String):
	var current_rank = get_stat_rank(stat_key)
	if current_rank <= 0:
		print("Cannot refund ", stat_key, ": Already at rank 0")
		return

	var refund_amount = get_upgrade_cost(current_rank - 1)
	coins += refund_amount

	match stat_key.to_lower():
		"speed":
			speed_rank -= 1
		"health_capacity":
			health_capacity_rank -= 1
		"regen":
			regen_rank -= 1
		"defense":
			defense_rank -= 1
		"damage":
			damage_rank -= 1
		"attack_range":
			attack_range_rank -= 1
		"area_size":
			area_size_rank -= 1
		"pickup_range":
			pickup_range_rank -= 1
		"attack_speed":
			attack_speed_rank -= 1
		"projectile_count":
			projectile_count_rank -= 1
		_:
			print("Error: Unknown stat key '", stat_key, "' in refund_stat")
			return

	update_stats()
	save_load_manager.save_player_stats(self)
	print("Refunded ", stat_key, ": Rank decreased to ", get_stat_rank(stat_key), ", refunded ", refund_amount, " coins")

func reset_temporary_stats():
	current_health = max_health
	level = 1
	experience = 0
	exp_to_next_level = 10
	print("Temporary stats reset: Max Health = ", max_health, ", Current Health = ", current_health, ", Level = ", level, ", Exp = ", experience)

func save_stats():
	save_load_manager.save_player_stats(self)

func load_stats():
	var data = save_load_manager.load_player_stats()
	if data.is_empty():
		return
	base_max_health = data.get("base_max_health", base_max_health)
	base_speed = data.get("base_speed", base_speed)
	base_regen_rate = data.get("base_regen_rate", base_regen_rate)
	base_defense = data.get("base_defense", base_defense)
	base_attack_range = data.get("base_attack_range", base_attack_range)
	base_area_size = data.get("base_area_size", base_area_size)
	base_pickup_range = data.get("base_pickup_range", base_pickup_range)
	base_attack_speed = data.get("base_attack_speed", base_attack_speed)
	base_projectile_count = data.get("base_projectile_count", base_projectile_count)
	speed_rank = data.get("speed_rank", speed_rank)
	health_capacity_rank = data.get("health_capacity_rank", health_capacity_rank)
	regen_rank = data.get("regen_rank", regen_rank)
	defense_rank = data.get("defense_rank", defense_rank)
	damage_rank = data.get("damage_rank", damage_rank)
	attack_range_rank = data.get("attack_range_rank", attack_range_rank)
	area_size_rank = data.get("area_size_rank", area_size_rank)
	pickup_range_rank = data.get("pickup_range_rank", pickup_range_rank)
	attack_speed_rank = data.get("attack_speed_rank", attack_speed_rank)
	projectile_count_rank = data.get("projectile_count_rank", projectile_count_rank)
	coins = data.get("coins", coins)
	update_stats()
