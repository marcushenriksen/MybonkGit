# MainMenu.gd
extends Node3D

@onready var camera_3d = $Camera3D
@onready var menu_panel = $MenuPanel
@onready var level_background = $LevelBackground

var title_label: Label
var play_button: Button
var upgrades_button: Button
var quests_button: Button
var settings_button: Button
var exit_button: Button
var coins_label: HBoxContainer
var delete_save_button: Button
var add_coins_button: Button
var vbox: VBoxContainer
var debug_vbox: VBoxContainer
var quest_panel: PanelContainer
var quest_list: VBoxContainer
var completed_progress_bar: ProgressBar
var completed_label: Label
var upgrades_panel: PanelContainer
var upgrades_list: VBoxContainer

# Preload icons
var ghost_icon: Texture = preload("res://icons/ghost_icon.png")  # Placeholder path
var skeleton_icon: Texture = preload("res://icons/skeleton_icon.png")  # Placeholder path
var coin_icon: Texture = preload("res://icons/coin_icon.png")  # Preload coin icon

var total_quests: int = 4  # Total number of quests defined in Quests.gd
const MAX_UPGRADE_RANK: int = 7  # Default max rank for most stats
const MAX_PROJECTILE_UPGRADE_RANK: int = 3  # Max rank for projectile_count

func _ready():
	print("MainMenu.gd _ready() called")
	# Set the game mode to MAIN_MENU
	GameState.current_game_mode = GameState.GameMode.MAIN_MENU
	
	# Dynamically position the camera
	var viewport_size = get_viewport().size
	var aspect_ratio = viewport_size.x / viewport_size.y
	camera_3d.position = Vector3(0, viewport_size.y * 0.1, viewport_size.x * 0.05 / aspect_ratio)
	camera_3d.rotation_degrees = Vector3(0, 0, 0)
	camera_3d.current = true
	
	# Configure MenuPanel
	menu_panel.set_deferred("anchors_preset", Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	print("MenuPanel size after setting: ", menu_panel.size)
	print("MenuPanel position: ", menu_panel.position)
	
	# Configure title label
	title_label = Label.new()
	title_label.name = "TitleLabel"
	title_label.text = "Game Name"
	title_label.set_deferred("anchors_preset", Control.PRESET_CENTER_TOP)
	title_label.set_deferred("offset_top", viewport_size.y * 0.1)
	title_label.set_deferred("anchor_left", 0.35)
	title_label.set_deferred("anchor_right", 0.65)
	var dynamic_font_size = max(32, viewport_size.y * 0.06)
	title_label.add_theme_font_size_override("font_size", dynamic_font_size)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_panel.add_child(title_label)
	
	# Configure VBoxContainer for main buttons
	vbox = VBoxContainer.new()
	vbox.name = "VBoxContainer"
	vbox.set_deferred("anchors_preset", Control.PRESET_CENTER)
	vbox.set_deferred("anchor_left", 0.35)
	vbox.set_deferred("anchor_right", 0.65)
	vbox.set_deferred("anchor_top", 0.25)
	vbox.set_deferred("anchor_bottom", 0.75)
	vbox.add_theme_constant_override("separation", viewport_size.y * 0.02)
	menu_panel.add_child(vbox)
	
	# Configure main buttons
	play_button = Button.new()
	play_button.name = "PlayButton"
	play_button.text = "PLAY"
	play_button.custom_minimum_size = Vector2(viewport_size.x * 0.3, viewport_size.y * 0.1)
	play_button.add_theme_font_size_override("font_size", viewport_size.y * 0.03)
	vbox.add_child(play_button)
	
	upgrades_button = Button.new()
	upgrades_button.name = "UpgradesButton"
	upgrades_button.text = "UPGRADES"
	upgrades_button.custom_minimum_size = Vector2(viewport_size.x * 0.3, viewport_size.y * 0.1)
	upgrades_button.add_theme_font_size_override("font_size", viewport_size.y * 0.03)
	vbox.add_child(upgrades_button)
	
	quests_button = Button.new()
	quests_button.name = "QuestsButton"
	quests_button.text = "QUESTS"
	quests_button.custom_minimum_size = Vector2(viewport_size.x * 0.3, viewport_size.y * 0.1)
	quests_button.add_theme_font_size_override("font_size", viewport_size.y * 0.03)
	vbox.add_child(quests_button)
	
	settings_button = Button.new()
	settings_button.name = "SettingsButton"
	settings_button.text = "SETTINGS"
	settings_button.custom_minimum_size = Vector2(viewport_size.x * 0.3, viewport_size.y * 0.1)
	settings_button.add_theme_font_size_override("font_size", viewport_size.y * 0.03)
	vbox.add_child(settings_button)
	
	exit_button = Button.new()
	exit_button.name = "ExitButton"
	exit_button.text = "EXIT"
	exit_button.custom_minimum_size = Vector2(viewport_size.x * 0.3, viewport_size.y * 0.1)
	exit_button.add_theme_font_size_override("font_size", viewport_size.y * 0.03)
	vbox.add_child(exit_button)
	
	# Configure a separate VBoxContainer for debug buttons (bottom-right)
	debug_vbox = VBoxContainer.new()
	debug_vbox.name = "DebugVBoxContainer"
	debug_vbox.set_deferred("anchors_preset", Control.PRESET_BOTTOM_RIGHT)
	debug_vbox.set_deferred("anchor_left", 0.85)
	debug_vbox.set_deferred("anchor_right", 0.95)
	debug_vbox.set_deferred("anchor_top", 0.85)
	debug_vbox.set_deferred("anchor_bottom", 0.95)
	debug_vbox.add_theme_constant_override("separation", viewport_size.y * 0.01)
	menu_panel.add_child(debug_vbox)
	
	# Configure Delete Save Files button (smaller)
	delete_save_button = Button.new()
	delete_save_button.name = "DeleteSaveButton"
	delete_save_button.text = "Delete Save Files"
	delete_save_button.custom_minimum_size = Vector2(viewport_size.x * 0.1, viewport_size.y * 0.05)
	delete_save_button.add_theme_font_size_override("font_size", viewport_size.y * 0.02)
	delete_save_button.connect("pressed", Callable(self, "_on_delete_save_files"))
	debug_vbox.add_child(delete_save_button)
	
	# Configure +200coins button (smaller)
	add_coins_button = Button.new()
	add_coins_button.name = "AddCoinsButton"
	add_coins_button.text = "+200coins"
	add_coins_button.custom_minimum_size = Vector2(viewport_size.x * 0.1, viewport_size.y * 0.05)
	add_coins_button.add_theme_font_size_override("font_size", viewport_size.y * 0.02)
	add_coins_button.connect("pressed", Callable(self, "_on_add_coins_pressed"))
	debug_vbox.add_child(add_coins_button)
	
	# Configure CoinsLabel
	coins_label = HBoxContainer.new()
	coins_label.name = "CoinsLabel"
	coins_label.anchors_preset = Control.PRESET_TOP_LEFT
	coins_label.offset_top = viewport_size.y * 0.02
	coins_label.offset_left = viewport_size.x * 0.02
	coins_label.add_theme_constant_override("separation", 5)
	
	var coin_count_label = Label.new()
	coin_count_label.text = str(PlayerStats.coins)
	coin_count_label.add_theme_font_size_override("font_size", viewport_size.y * 0.025)
	coins_label.add_child(coin_count_label)
	
	var coin_icon_label = TextureRect.new()
	coin_icon_label.texture = coin_icon
	coin_icon_label.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon_label.custom_minimum_size = Vector2(24, 24)
	coins_label.add_child(coin_icon_label)
	
	menu_panel.add_child(coins_label)
	
	await get_tree().process_frame
	print("CoinsLabel position after setting: ", coins_label.position)
	print("CoinsLabel size: ", coins_label.size)
	
	# Connect button signals
	var error = play_button.connect("pressed", Callable(self, "_on_play_pressed"))
	if error == OK: print("Play button connected successfully")
	else: print("Failed to connect Play button: ", error)
	
	error = upgrades_button.connect("pressed", Callable(self, "_on_upgrades_pressed"))
	if error == OK: print("Upgrades button connected successfully")
	else: print("Failed to connect Upgrades button: ", error)
	
	error = quests_button.connect("pressed", Callable(self, "_on_quests_pressed"))
	if error == OK: print("Quests button connected successfully")
	else: print("Failed to connect Quests button: ", error)
	
	error = settings_button.connect("pressed", Callable(self, "_on_settings_pressed"))
	if error == OK: print("Settings button connected successfully")
	else: print("Failed to connect Settings button: ", error)
	
	error = exit_button.connect("pressed", Callable(self, "_on_exit_pressed"))
	if error == OK: print("Exit button connected successfully")
	else: print("Failed to connect Exit button: ", error)
	
	GameState.save_game()
	GameState.hide_ui()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_play_pressed():
	print("Play button pressed - Before reset: Max Health = ", PlayerStats.max_health, ", Current Health = ", PlayerStats.current_health)
	# Reset temporary stats for the new run
	PlayerStats.reset_temporary_stats()
	print("Play button pressed - After reset: Max Health = ", PlayerStats.max_health, ", Current Health = ", PlayerStats.current_health)
	GameState.update_health(PlayerStats.current_health)
	print("Player health reset to: ", PlayerStats.current_health)
	GameState.current_game_mode = GameState.GameMode.PLAYING
	get_tree().change_scene_to_file("res://Level.tscn")
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	GameState.show_ui()

func _on_add_coins_pressed():
	print("Adding 200 coins")
	PlayerStats.add_coins(200)
	update_ui()

func _on_upgrades_pressed():
	print("Upgrades button pressed")
	title_label.visible = false
	vbox.visible = false
	debug_vbox.visible = false
	
	upgrades_panel = PanelContainer.new()
	upgrades_panel.name = "UpgradesPanel"
	upgrades_panel.anchors_preset = Control.PRESET_CENTER
	upgrades_panel.anchor_left = 0.1
	upgrades_panel.anchor_right = 0.9
	upgrades_panel.anchor_top = 0.12
	upgrades_panel.anchor_bottom = 0.85
	upgrades_panel.add_theme_stylebox_override("panel", StyleBoxFlat.new())
	var style = upgrades_panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = Color("0a2d1a")
	style.set_border_width_all(2)
	style.border_color = Color("4a7c4a")
	style.set_corner_radius_all(8)
	style.content_margin_top = 10
	menu_panel.add_child(upgrades_panel)
	
	var content = VBoxContainer.new()
	content.name = "Content"
	content.anchors_preset = Control.PRESET_FULL_RECT
	content.offset_left = 10
	content.offset_top = 10
	content.offset_right = -10
	content.offset_bottom = -10
	content.add_theme_constant_override("separation", 10)
	upgrades_panel.add_child(content)
	
	# Add header
	var header_label = Label.new()
	header_label.name = "HeaderLabel"
	header_label.text = "Permanent Upgrades"
	header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_label.add_theme_font_size_override("font_size", 24)
	content.add_child(header_label)
	
	# Add scroll container for upgrades list
	var scroll_container = ScrollContainer.new()
	scroll_container.name = "ScrollContainer"
	scroll_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll_container)
	
	upgrades_list = VBoxContainer.new()
	upgrades_list.name = "UpgradesList"
	upgrades_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrades_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upgrades_list.alignment = BoxContainer.ALIGNMENT_CENTER
	upgrades_list.add_theme_constant_override("separation", 10)
	scroll_container.add_child(upgrades_list)
	
	# Add upgrade entries for each stat
	var stats = [
		{"name": "Movement Speed", "key": "speed", "effect": "+5% per rank", "bonus_per_rank": 5.0, "max_rank": MAX_UPGRADE_RANK},
		{"name": "Health Capacity", "key": "health_capacity", "effect": "+10% max health per rank", "bonus_per_rank": 10.0, "max_rank": MAX_UPGRADE_RANK},
		{"name": "Health Regeneration", "key": "regen", "effect": "+10% regen per rank", "bonus_per_rank": 10.0, "max_rank": MAX_UPGRADE_RANK},
		{"name": "Defense", "key": "defense", "effect": "+10% damage reduction per rank", "bonus_per_rank": 10.0, "max_rank": MAX_UPGRADE_RANK},
		{"name": "Damage", "key": "damage", "effect": "+10% damage per rank", "bonus_per_rank": 10.0, "max_rank": MAX_UPGRADE_RANK},
		{"name": "Attack Range", "key": "attack_range", "effect": "+10% range per rank", "bonus_per_rank": 10.0, "max_rank": MAX_UPGRADE_RANK},
		{"name": "Area / Projectile Size", "key": "area_size", "effect": "+5% size per rank", "bonus_per_rank": 5.0, "max_rank": MAX_UPGRADE_RANK},
		{"name": "Pickup Range", "key": "pickup_range", "effect": "+15% pickup range per rank", "bonus_per_rank": 15.0, "max_rank": MAX_UPGRADE_RANK},
		{"name": "Attack Speed", "key": "attack_speed", "effect": "+10% attack speed per rank", "bonus_per_rank": 10.0, "max_rank": MAX_UPGRADE_RANK},
		{"name": "Projectile Count", "key": "projectile_count", "effect": "+1 projectile per rank", "bonus_per_rank": 1.0, "max_rank": MAX_PROJECTILE_UPGRADE_RANK}
	]
	
	for stat in stats:
		var upgrade_entry = HBoxContainer.new()
		upgrade_entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		upgrade_entry.add_theme_constant_override("separation", 10)
		
		# Left side: Stat name, rank, and total bonus
		var left_side = VBoxContainer.new()
		left_side.name = "LeftSide"
		left_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_side.add_theme_constant_override("separation", 5)
		
		var stat_label = Label.new()
		stat_label.name = "StatLabel"
		stat_label.text = stat.name + " (Rank " + str(PlayerStats.get_stat_rank(stat.key)) + "/" + str(stat.max_rank) + ")"
		stat_label.add_theme_font_size_override("font_size", 16)
		left_side.add_child(stat_label)
		
		var effect_label = Label.new()
		effect_label.name = "EffectLabel"
		effect_label.text = stat.effect
		effect_label.add_theme_font_size_override("font_size", 12)
		left_side.add_child(effect_label)
		
		var bonus_label = Label.new()
		bonus_label.name = "BonusLabel"
		var current_rank = PlayerStats.get_stat_rank(stat.key)
		var total_bonus = current_rank * stat.bonus_per_rank
		bonus_label.text = "Total Current Bonus: +" + (str(total_bonus) + "%" if stat.key != "projectile_count" else str(current_rank))
		bonus_label.add_theme_font_size_override("font_size", 12)
		bonus_label.add_theme_color_override("font_color", Color(0, 1, 0))
		left_side.add_child(bonus_label)
		
		# Rank indicator (progress bar style)
		var rank_container = HBoxContainer.new()
		rank_container.name = "RankContainer"
		rank_container.add_theme_constant_override("separation", 5)
		for i in range(stat.max_rank):
			var rank_slot = TextureRect.new()
			rank_slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rank_slot.custom_minimum_size = Vector2(16, 16)
			if i < current_rank:
				rank_slot.modulate = Color(0, 1, 0)  # Green for filled slots
			else:
				rank_slot.modulate = Color(0.5, 0.5, 0.5, 0.5)  # Gray for empty slots
			rank_container.add_child(rank_slot)
		left_side.add_child(rank_container)
		
		upgrade_entry.add_child(left_side)
		
		# Right side: Upgrade and Refund buttons
		var right_side = HBoxContainer.new()
		right_side.name = "RightSide"
		right_side.size_flags_horizontal = Control.SIZE_SHRINK_END
		right_side.add_theme_constant_override("separation", 5)
		
		var upgrade_button = Button.new()
		upgrade_button.name = "UpgradeButton"
		var cost = PlayerStats.get_upgrade_cost(PlayerStats.get_stat_rank(stat.key))
		# Custom cost scaling for projectile_count (1000, 2000, 4000)
		if stat.key == "projectile_count":
			var rank = PlayerStats.get_stat_rank(stat.key)
			cost = 1000 * pow(2, rank)  # 1000 for rank 0, 2000 for rank 1, 4000 for rank 2
		upgrade_button.text = "Upgrade " + str(cost)
		upgrade_button.icon = coin_icon
		upgrade_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		upgrade_button.add_theme_constant_override("icon_max_width", 34)
		upgrade_button.connect("pressed", Callable(self, "_on_upgrade_pressed").bind(stat.key))
		right_side.add_child(upgrade_button)
		
		var refund_button = Button.new()
		refund_button.name = "RefundButton"
		refund_button.text = "Refund"
		refund_button.disabled = PlayerStats.get_stat_rank(stat.key) <= 0
		refund_button.connect("pressed", Callable(self, "_on_refund_pressed").bind(stat.key))
		right_side.add_child(refund_button)
		
		upgrade_entry.add_child(right_side)
		
		upgrades_list.add_child(upgrade_entry)
		var separator = HSeparator.new()
		separator.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		upgrades_list.add_child(separator)
	
	# Add close button at the bottom center
	var close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = "Close"
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.connect("pressed", Callable(self, "_on_close_upgrades_panel"))
	content.add_child(close_button)

func _on_upgrade_pressed(stat_key: String):
	if PlayerStats.upgrade_stat(stat_key):
		update_ui()
		update_upgrades_panel()
	else:
		# Show a popup for the failed upgrade
		var message = "Not enough coins to upgrade " + stat_key + "!\nNeed " + str(PlayerStats.get_upgrade_cost(PlayerStats.get_stat_rank(stat_key))) + ", have " + str(PlayerStats.coins)
		var failed_popup = load("res://FailedUpgradePopup.gd").new(message)
		get_tree().current_scene.add_child(failed_popup)

func _on_refund_pressed(stat_key: String):
	PlayerStats.refund_stat(stat_key)
	update_ui()
	update_upgrades_panel()

func update_upgrades_panel():
	for child in upgrades_list.get_children():
		if child is HBoxContainer:
			var stat_label = child.get_node("LeftSide/StatLabel")
			var bonus_label = child.get_node("LeftSide/BonusLabel")
			var rank_container = child.get_node("LeftSide/RankContainer")
			var right_side = child.get_node("RightSide")
			var upgrade_button = right_side.get_node("UpgradeButton")
			var refund_button = right_side.get_node("RefundButton")
			var stat_key = get_stat_key_from_entry(child)
			
			# Update stat label with current rank
			if stat_label:
				var max_rank = MAX_PROJECTILE_UPGRADE_RANK if stat_key == "projectile_count" else MAX_UPGRADE_RANK
				stat_label.text = get_stat_name_from_entry(child) + " (Rank " + str(PlayerStats.get_stat_rank(stat_key)) + "/" + str(max_rank) + ")"
			
			# Update total bonus
			if bonus_label:
				var stats = [
					{"name": "Movement Speed", "key": "speed", "bonus_per_rank": 5.0},
					{"name": "Health Capacity", "key": "health_capacity", "bonus_per_rank": 10.0},
					{"name": "Health Regeneration", "key": "regen", "bonus_per_rank": 10.0},
					{"name": "Defense", "key": "defense", "bonus_per_rank": 10.0},
					{"name": "Damage", "key": "damage", "bonus_per_rank": 10.0},
					{"name": "Attack Range", "key": "attack_range", "bonus_per_rank": 10.0},
					{"name": "Area / Projectile Size", "key": "area_size", "bonus_per_rank": 5.0},
					{"name": "Pickup Range", "key": "pickup_range", "bonus_per_rank": 15.0},
					{"name": "Attack Speed", "key": "attack_speed", "bonus_per_rank": 10.0},
					{"name": "Projectile Count", "key": "projectile_count", "bonus_per_rank": 1.0}
				]
				var stat_info = stats.filter(func(s): return s.key == stat_key)[0]
				var current_rank = PlayerStats.get_stat_rank(stat_key)
				var total_bonus = current_rank * stat_info.bonus_per_rank
				bonus_label.text = "Total Current Bonus: +" + (str(total_bonus) + "%" if stat_key != "projectile_count" else str(current_rank))
			
			# Update rank indicators
			if rank_container:
				var current_rank = PlayerStats.get_stat_rank(stat_key)
				var max_rank = MAX_PROJECTILE_UPGRADE_RANK if stat_key == "projectile_count" else MAX_UPGRADE_RANK
				for i in range(max_rank):
					var rank_slot = rank_container.get_child(i)
					if i < current_rank:
						rank_slot.modulate = Color(0, 1, 0)  # Green for filled slots
					else:
						rank_slot.modulate = Color(0.5, 0.5, 0.5, 0.5)  # Gray for empty slots
			
			# Update upgrade button with cost and coin icon
			if upgrade_button:
				var cost = PlayerStats.get_upgrade_cost(PlayerStats.get_stat_rank(stat_key))
				# Custom cost scaling for projectile_count (1000, 2000, 4000)
				if stat_key == "projectile_count":
					var rank = PlayerStats.get_stat_rank(stat_key)
					cost = 1000 * pow(2, rank)  # 1000 for rank 0, 2000 for rank 1, 4000 for rank 2
				upgrade_button.text = "Upgrade " + str(cost)
			
			# Update refund button
			if refund_button:
				refund_button.disabled = PlayerStats.get_stat_rank(stat_key) <= 0

func get_stat_key_from_entry(entry: HBoxContainer) -> String:
	var stat_label = entry.get_node("LeftSide/StatLabel")
	if stat_label:
		var text = stat_label.text.split(" (")[0]
		var stats = {
			"Movement Speed": "speed",
			"Health Capacity": "health_capacity",
			"Health Regeneration": "regen",
			"Defense": "defense",
			"Damage": "damage",
			"Attack Range": "attack_range",
			"Area / Projectile Size": "area_size",
			"Pickup Range": "pickup_range",
			"Attack Speed": "attack_speed",
			"Projectile Count": "projectile_count"
		}
		return stats.get(text, "speed")
	return "speed"

func get_stat_name_from_entry(entry: HBoxContainer) -> String:
	var stat_label = entry.get_node("LeftSide/StatLabel")
	if stat_label:
		return stat_label.text.split(" (")[0]
	return "Movement Speed"

func _on_close_upgrades_panel():
	upgrades_panel.queue_free()
	upgrades_panel = null
	upgrades_list = null
	title_label.visible = true
	vbox.visible = true
	debug_vbox.visible = true
	var coin_count_label = coins_label.get_child(0)
	coin_count_label.text = str(PlayerStats.coins)

func _on_quests_pressed():
	print("Quests button pressed")
	title_label.visible = false
	vbox.visible = false
	debug_vbox.visible = false
	
	quest_panel = PanelContainer.new()
	quest_panel.name = "QuestPanel"
	quest_panel.anchors_preset = Control.PRESET_CENTER
	quest_panel.anchor_left = 0.1
	quest_panel.anchor_right = 0.9
	quest_panel.anchor_top = 0.12
	quest_panel.anchor_bottom = 0.85
	quest_panel.add_theme_stylebox_override("panel", StyleBoxFlat.new())
	var style = quest_panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = Color("0a2d1a")
	style.set_border_width_all(2)
	style.border_color = Color("4a7c4a")
	style.set_corner_radius_all(8)
	style.content_margin_top = 10
	menu_panel.add_child(quest_panel)
	
	var content = VBoxContainer.new()
	content.name = "Content"
	content.anchors_preset = Control.PRESET_FULL_RECT
	content.offset_left = 10
	content.offset_top = 100
	content.offset_right = -10
	content.offset_bottom = -10
	quest_panel.add_child(content)
	
	var header = HBoxContainer.new()
	header.name = "Header"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("margin_top", 25)
	
	completed_label = Label.new()
	completed_label.name = "CompletedLabel"
	completed_label.text = "Completed: "
	completed_label.add_theme_font_size_override("font_size", 24)
	completed_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(completed_label)
	
	completed_progress_bar = ProgressBar.new()
	completed_progress_bar.name = "CompletedProgressBar"
	completed_progress_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	completed_progress_bar.custom_minimum_size = Vector2(195, 26)
	completed_progress_bar.max_value = total_quests
	completed_progress_bar.value = 0
	completed_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	completed_progress_bar.add_theme_stylebox_override("fill", StyleBoxFlat.new())
	completed_progress_bar.get_theme_stylebox("fill").bg_color = Color(0, 1, 0, 0.7)
	completed_progress_bar.get_theme_stylebox("fill").corner_radius_top_left = 4
	completed_progress_bar.get_theme_stylebox("fill").corner_radius_top_right = 4
	completed_progress_bar.get_theme_stylebox("fill").corner_radius_bottom_right = 4
	completed_progress_bar.get_theme_stylebox("fill").corner_radius_bottom_left = 4
	completed_progress_bar.add_theme_stylebox_override("background", StyleBoxFlat.new())
	completed_progress_bar.get_theme_stylebox("background").bg_color = Color(0.2, 0.2, 0.2, 0.7)
	completed_progress_bar.get_theme_stylebox("background").corner_radius_top_left = 4
	completed_progress_bar.get_theme_stylebox("background").corner_radius_top_right = 4
	completed_progress_bar.get_theme_stylebox("background").corner_radius_bottom_right = 4
	completed_progress_bar.get_theme_stylebox("background").corner_radius_bottom_left = 4
	update_completion_progress()
	header.add_child(completed_progress_bar)
	
	content.add_child(header)
	
	var scroll_container = ScrollContainer.new()
	scroll_container.name = "ScrollContainer"
	scroll_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll_container)
	
	quest_list = VBoxContainer.new()
	quest_list.name = "QuestList"
	quest_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quest_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	quest_list.alignment = BoxContainer.ALIGNMENT_CENTER
	quest_list.add_theme_constant_override("separation", 10)
	scroll_container.add_child(quest_list)
	
	var close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = "Close"
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.connect("pressed", Callable(self, "_on_close_quest_panel"))
	content.add_child(close_button)
	
	update_quest_list()

func update_completion_progress():
	var completed_count = 0
	for quest in Quests.quests:
		if quest.completed:
			completed_count += 1
	completed_progress_bar.value = completed_count
	completed_label.text = "Completed: " + str(completed_count) + " / " + str(total_quests)

func update_quest_list():
	for child in quest_list.get_children():
		child.queue_free()
	
	for quest in Quests.quests:
		var quest_entry = HBoxContainer.new()
		quest_entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quest_entry.add_theme_constant_override("separation", 10)
		
		var left_side = HBoxContainer.new()
		left_side.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		quest_entry.add_child(left_side)
		
		var middle_side = HBoxContainer.new()
		middle_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		middle_side.add_theme_constant_override("separation", 5)
		
		var icon = TextureRect.new()
		if quest.enemy_type == "Ghost":
			icon.texture = ghost_icon
		elif quest.enemy_type == "Skeleton":
			icon.texture = skeleton_icon
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(24, 24)
		middle_side.add_child(icon)
		
		var task_label = Label.new()
		var task = quest.description
		task_label.text = task
		task_label.add_theme_font_size_override("font_size", 16)
		task_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		middle_side.add_child(task_label)
		
		quest_entry.add_child(middle_side)
		
		var middle_right_side = HBoxContainer.new()
		middle_right_side.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		middle_right_side.add_theme_constant_override("separation", 5)
		
		var progress_bar = null
		if quest.type == "multi_run" and not quest.completed:
			progress_bar = ProgressBar.new()
			progress_bar.max_value = quest.kill_target
			progress_bar.value = min(quest.kills, quest.kill_target)
			progress_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			progress_bar.custom_minimum_size = Vector2(120, 12)
			progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			progress_bar.add_theme_stylebox_override("fill", StyleBoxFlat.new())
			progress_bar.get_theme_stylebox("fill").bg_color = Color(0, 1, 0, 0.7)
			progress_bar.get_theme_stylebox("fill").corner_radius_top_left = 2
			progress_bar.get_theme_stylebox("fill").corner_radius_top_right = 2
			progress_bar.get_theme_stylebox("fill").corner_radius_bottom_right = 2
			progress_bar.get_theme_stylebox("fill").corner_radius_bottom_left = 2
			progress_bar.add_theme_stylebox_override("background", StyleBoxFlat.new())
			progress_bar.get_theme_stylebox("background").bg_color = Color(0.2, 0.2, 0.2, 0.7)
			progress_bar.get_theme_stylebox("background").corner_radius_top_left = 2
			progress_bar.get_theme_stylebox("background").corner_radius_top_right = 2
			progress_bar.get_theme_stylebox("background").corner_radius_bottom_right = 2
			progress_bar.get_theme_stylebox("background").corner_radius_bottom_left = 2
			middle_right_side.add_child(progress_bar)
		
		quest_entry.add_child(middle_right_side)
		
		var right_side = HBoxContainer.new()
		right_side.size_flags_horizontal = Control.SIZE_SHRINK_END
		right_side.add_theme_constant_override("separation", 5)
		
		var reward_row = HBoxContainer.new()
		reward_row.add_theme_constant_override("separation", 5)
		var reward_value = Label.new()
		reward_value.name = "RewardValue"
		reward_value.text = str(quest.reward_coins)
		reward_row.add_child(reward_value)
		var reward_icon = TextureRect.new()
		reward_icon.texture = coin_icon
		reward_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		reward_icon.custom_minimum_size = Vector2(24, 24)
		reward_row.add_child(reward_icon)
		
		if quest.completed and not quest.reward_collected:
			var collect_button = Button.new()
			collect_button.text = "Collect Reward"
			collect_button.size_flags_horizontal = Control.SIZE_SHRINK_END
			collect_button.add_theme_font_size_override("font_size", 14)
			collect_button.connect("pressed", Callable(self, "_on_collect_reward").bind(quest, reward_value))
			reward_row.add_child(collect_button)
		
		right_side.add_child(reward_row)
		
		quest_entry.add_child(right_side)
		
		if quest.completed and quest.reward_collected:
			var completed_indicator = Label.new()
			completed_indicator.text = "Completed"
			completed_indicator.add_theme_color_override("font_color", Color(0, 1, 0))
			completed_indicator.add_theme_font_size_override("font_size", 16)
			completed_indicator.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			quest_entry.add_child(completed_indicator)
		
		quest_list.add_child(quest_entry)
		var separator = HSeparator.new()
		separator.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quest_list.add_child(separator)

func _on_collect_reward(quest: Dictionary, reward_value_label: Label):
	var tween = create_tween()
	tween.tween_property(reward_value_label, "text", "0", 1.0).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	
	var start_pos = reward_value_label.global_position + Vector2(reward_value_label.size.x / 2, reward_value_label.size.y)
	var end_pos = coins_label.global_position + Vector2(coins_label.size.x / 2, 0)
	
	var direction = (end_pos - start_pos).normalized()
	var distance = start_pos.distance_to(end_pos)
	
	var coin_count = int(quest.reward_coins)
	var coins_to_animate = min(coin_count, 10)
	var _coin_value_per_animation = coin_count / float(coins_to_animate)
	
	for i in range(coins_to_animate):
		var progress = float(i) / (coins_to_animate - 1) if coins_to_animate > 1 else 0.5
		var offset = direction * (progress * distance)
		var coin = TextureRect.new()
		coin.texture = coin_icon
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin.custom_minimum_size = Vector2(16, 16)
		coin.position = start_pos + offset
		menu_panel.add_child(coin)
		print("Added coin at: ", coin.position)
		
		var coin_tween = create_tween()
		coin_tween.tween_property(coin, "position", end_pos + Vector2(randf_range(-5, 5), randf_range(-5, 5)), 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		coin_tween.tween_callback(coin.queue_free)
	
	var current_coins = int(coins_label.get_child(0).text)
	var new_coins = current_coins + coin_count
	var coin_tween_label = create_tween()
	coin_tween_label.tween_property(coins_label.get_child(0), "text", str(new_coins), 1.0).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC).from_current().as_relative()
	
	await tween.finished
	Quests.collect_reward(quest)
	update_quest_list()

func _on_delete_save_files():
	var save_path = "user://quests.json"
	if FileAccess.file_exists(save_path):
		var dir = DirAccess.open("user://")
		if dir:
			dir.remove(save_path)
			print("Save file deleted successfully")
		else:
			print("Error: Could not open user directory")
	else:
		print("No save file to delete")
	get_tree().reload_current_scene()

func _on_close_quest_panel():
	quest_panel.queue_free()
	quest_panel = null
	quest_list = null
	completed_progress_bar = null
	completed_label = null
	title_label.visible = true
	vbox.visible = true
	debug_vbox.visible = true
	var coin_count_label = coins_label.get_child(0)
	coin_count_label.text = str(PlayerStats.coins)

func _on_settings_pressed():
	print("Settings button pressed")
	pass

func _on_exit_pressed():
	print("Exit button pressed")
	get_tree().quit()

func update_ui():
	var coin_count_label = coins_label.get_child(0)
	coin_count_label.text = str(PlayerStats.coins)
