# Quests.gd
extends Node

# Quest data structure
var quests = [
	{
		"id": "quest_1",
		"name": "Ghost Slayer (Single Run)",
		"description": "Kill 2 Ghosts in a single run.",
		"type": "single_run",
		"enemy_type": "Ghost",
		"kill_target": 2,
		"kills": 0,
		"reward_coins": 50,
		"completed": false,
		"reward_collected": false
	},
	{
		"id": "quest_2",
		"name": "Ghost Exterminator (Multi-Run)",
		"description": "Kill 5 Ghosts across multiple runs.",
		"type": "multi_run",
		"enemy_type": "Ghost",
		"kill_target": 5,
		"kills": 0,
		"reward_coins": 100,
		"completed": false,
		"reward_collected": false
	},
	{
		"id": "quest_3",
		"name": "Skeleton Slayer (Single Run)",
		"description": "Kill 2 Skeletons in a single run.",
		"type": "single_run",
		"enemy_type": "Skeleton",
		"kill_target": 2,
		"kills": 0,
		"reward_coins": 50,
		"completed": false,
		"reward_collected": false
	},
	{
		"id": "quest_4",
		"name": "Skeleton Exterminator (Multi-Run)",
		"description": "Kill 5 Skeletons across multiple runs.",
		"type": "multi_run",
		"enemy_type": "Skeleton",
		"kill_target": 5,
		"kills": 0,
		"reward_coins": 100,
		"completed": false,
		"reward_collected": false
	}
]

# Track completed quests during the current run
var completed_quests_this_run: Array = []

# Reference to SaveLoadManager
var save_load_manager: Node

func _ready():
	save_load_manager = get_node("/root/SaveLoadManager")
	load_quests()

func enemy_killed(enemy_type: String):
	# Update quest progress for each quest
	for quest in quests:
		if quest.completed:
			continue
		if quest.enemy_type.to_lower() == enemy_type.to_lower():
			if quest.type == "multi_run":
				quest.kills += 1
				check_quest_completion(quest)
			if quest.type == "single_run":
				if enemy_type.to_lower() == "ghost":
					quest.kills = GameState.ghost_kills_this_run
					check_quest_completion(quest)
				elif enemy_type.to_lower() == "skeleton":
					quest.kills = GameState.skeleton_kills_this_run
					check_quest_completion(quest)

func check_quest_completion(quest: Dictionary):
	if quest.kills >= quest.kill_target and not quest.completed:
		quest.completed = true
		# Add the quest name to the completed quests list
		if not completed_quests_this_run.has(quest.name):
			completed_quests_this_run.append(quest.name)
			print("Quest completed and added to completed_quests_this_run: ", quest.name)
		save_quests()
		print("Quest completed: ", quest.name, " - Ready to collect ", quest.reward_coins, " coins!")

func get_completed_quests_this_run() -> Array:
	return completed_quests_this_run

func collect_reward(quest: Dictionary):
	if quest.completed and not quest.reward_collected:
		quest.reward_collected = true
		PlayerStats.add_coins(quest.reward_coins)
		save_quests()
		print("Reward collected for ", quest.name, ": ", quest.reward_coins, " coins!")

func reset_single_run_quests():
	# Reset single-run quest counters for incomplete quests
	for quest in quests:
		if quest.type == "single_run" and not quest.completed:
			quest.kills = 0
	# Clear the completed quests list after displaying in DeathPopup
	completed_quests_this_run.clear()
	print("Single-run quests reset")

func save_quests():
	save_load_manager.save_quests(quests)

func load_quests():
	var save_data = save_load_manager.load_quests()
	if save_data.is_empty():
		print("No quests file found, creating new save")
		save_quests()
		return
	for saved_quest in save_data:
		for quest in quests:
			if quest.id == saved_quest.id:
				quest.kills = saved_quest.kills
				quest.completed = saved_quest.completed
				quest.reward_collected = saved_quest.reward_collected if "reward_collected" in saved_quest else false
	print("Quests loaded successfully")
