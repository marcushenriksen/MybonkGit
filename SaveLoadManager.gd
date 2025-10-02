# SaveLoadManager.gd
extends Node

# Save player stats (excluding current_health)
func save_player_stats(stats: Node):
	var save_data = {
		"base_max_health": stats.base_max_health,
		"base_speed": stats.base_speed,
		"base_regen_rate": stats.base_regen_rate,
		"base_defense": stats.base_defense,
		"base_attack_range": stats.base_attack_range,
		"base_area_size": stats.base_area_size,
		"base_pickup_range": stats.base_pickup_range,
		"base_attack_speed": stats.base_attack_speed,
		"base_projectile_count": stats.base_projectile_count,  # Added
		"speed_rank": stats.speed_rank,
		"health_capacity_rank": stats.health_capacity_rank,
		"regen_rank": stats.regen_rank,
		"defense_rank": stats.defense_rank,
		"damage_rank": stats.damage_rank,
		"attack_range_rank": stats.attack_range_rank,
		"area_size_rank": stats.area_size_rank,
		"pickup_range_rank": stats.pickup_range_rank,
		"attack_speed_rank": stats.attack_speed_rank,
		"projectile_count_rank": stats.projectile_count_rank,  # Added
		"coins": stats.coins
		# Removed "current_health", "base_damage", and "damage"
	}
	var file = FileAccess.open("user://player_stats.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(save_data))

# Load player stats (excluding current_health)
func load_player_stats() -> Dictionary:
	if FileAccess.file_exists("user://player_stats.json"):
		var file = FileAccess.open("user://player_stats.json", FileAccess.READ)
		var data = JSON.parse_string(file.get_as_text())
		# Ensure compatibility with old save files by providing defaults for new properties
		data["base_projectile_count"] = data.get("base_projectile_count", 1)
		data["projectile_count_rank"] = data.get("projectile_count_rank", 0)
		# Remove obsolete properties if they exist
		data.erase("base_damage")
		data.erase("damage")
		return data
	return {}

# Save quests (unchanged)
func save_quests(quests: Array):
	var save_data = []
	for quest in quests:
		save_data.append({
			"id": quest.id,
			"kills": quest.kills,
			"completed": quest.completed,
			"reward_collected": quest.reward_collected
		})
	var save_file = FileAccess.open("user://quests.json", FileAccess.WRITE)
	if save_file:
		save_file.store_string(JSON.stringify(save_data, "  "))
		save_file.close()
		print("Quests saved successfully")
	else:
		print("Error: Failed to save quests")

# Load quests (unchanged)
func load_quests() -> Array:
	if FileAccess.file_exists("user://quests.json"):
		var save_file = FileAccess.open("user://quests.json", FileAccess.READ)
		if save_file:
			var json = JSON.new()
			var error = json.parse(save_file.get_as_text())
			save_file.close()
			if error == OK:
				var save_data = json.data
				return save_data
			else:
				print("Error: Failed to parse quests file - ", error)
		else:
			print("Error: Failed to open quests file")
	return []
