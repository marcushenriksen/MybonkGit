# GameState.gd
extends Node

# Define the GameMode enum
enum GameMode { MAIN_MENU, PLAYING, GAME_OVER, PAUSED }

# Track the current game mode
var current_game_mode: GameMode = GameMode.MAIN_MENU

# Reference to PlayerStats autoload
var player_stats = null

# UI references
var ui_instance: CanvasLayer = null
var health_bar: ProgressBar = null
var experience_bar: ProgressBar = null
var coins_label: HBoxContainer = null
var level_label: Label = null
var timer_label: Label = null
var kills_label: HBoxContainer = null

# Experience and level system (resets on death)
var current_level: int = 1
var current_exp: int = 0
var exp_to_next_level: int = 10

# Coins collected during the current run (temporary, resets on death)
var coins_collected_this_run: int = 0

# Single-run quest counters
var ghost_kills_this_run: int = 0
var skeleton_kills_this_run: int = 0

# Timer for tracking survival time
var survival_time: float = 0.0
var timer_active: bool = false

# Track last health to avoid log spam
var last_health: float = -1.0

# Preload the coin logo texture
var coin_logo: Texture = preload("res://icons/coin_icon.png")

# Track unlocked attacks (temporary, resets on new run)
var unlocked_attacks: Dictionary = {
	"MeleeAttack": true,  # Unlocked by default
	"SpearThrow": false,  # Locked by default
	"SpikesAttack": false  # Locked by default (replaced GarlicAttack)
}

# Track remaining rejects for the run
var rejects_remaining: int = 2  # Player can reject up to 2 times per run

# Signal emitted when the player levels up
signal level_up(new_level: int)
# Signals for damage events
signal player_damaged(amount: float, position: Vector3)
signal enemy_damaged(amount: float, position: Vector3)

func _ready():
	player_stats = PlayerStats
	load_game()
	var current_scene = get_tree().current_scene
	if current_scene and current_scene.name != "MainMenu":
		current_game_mode = GameMode.PLAYING
		create_hud()
		call_deferred("_add_ui_deferred")
		timer_active = true
	
	# Connect the level_up signal to show the popup
	connect("level_up", Callable(self, "_on_level_up"))

func _process(delta):
	if timer_active and current_game_mode == GameMode.PLAYING:
		survival_time += delta
		update_ui()

func _on_level_up(new_level: int):
	# Debug prints to check values
	print("Level up triggered! New level: ", new_level)
	print("unlocked_attacks[SpearThrow]: ", unlocked_attacks["SpearThrow"])
	print("unlocked_attacks[SpikesAttack]: ", unlocked_attacks["SpikesAttack"])
	
	# Pause the game while the level-up popup is active
	current_game_mode = GameMode.PAUSED
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	# Instantiate the LevelUpPopup
	var level_up_popup = preload("res://LevelUpPopup.gd").new(new_level, rejects_remaining)
	get_tree().root.add_child(level_up_popup)

func create_hud():
	ui_instance = CanvasLayer.new()
	ui_instance.name = "CanvasLayer"

	experience_bar = ProgressBar.new()
	experience_bar.name = "ExperienceBar"
	experience_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 0)
	experience_bar.custom_minimum_size = Vector2(0, 3)
	experience_bar.show_percentage = false
	experience_bar.add_theme_stylebox_override("fill", StyleBoxFlat.new())
	var exp_fill = experience_bar.get_theme_stylebox("fill") as StyleBoxFlat
	exp_fill.bg_color = Color(0, 0.5, 1)
	exp_fill.set_corner_radius_all(2)
	experience_bar.add_theme_stylebox_override("background", StyleBoxFlat.new())
	var exp_bg = experience_bar.get_theme_stylebox("background") as StyleBoxFlat
	exp_bg.bg_color = Color(0.1, 0.1, 0.1)
	exp_bg.set_corner_radius_all(2)
	ui_instance.add_child(experience_bar)

	level_label = Label.new()
	level_label.name = "LevelLabel"
	level_label.text = "Lvl " + str(current_level)
	level_label.add_theme_font_size_override("font_size", 16)
	level_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 0)
	level_label.offset_top = 29
	level_label.offset_right = -5
	ui_instance.add_child(level_label)

	var hud = MarginContainer.new()
	hud.name = "HUD"
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	hud.add_theme_constant_override("margin_top", 30)
	hud.add_theme_constant_override("margin_left", 10)
	hud.add_theme_constant_override("margin_right", 10)
	hud.add_theme_constant_override("margin_bottom", 10)
	ui_instance.add_child(hud)

	var vbox = VBoxContainer.new()
	vbox.name = "VBoxContainer"
	vbox.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 0)
	vbox.add_theme_constant_override("separation", 5)
	hud.add_child(vbox)

	health_bar = ProgressBar.new()
	health_bar.name = "HealthBar"
	health_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	health_bar.custom_minimum_size = Vector2(200, 20)
	health_bar.show_percentage = false
	health_bar.add_theme_stylebox_override("fill", StyleBoxFlat.new())
	var health_fill = health_bar.get_theme_stylebox("fill") as StyleBoxFlat
	health_fill.bg_color = Color(1, 0, 0)
	health_fill.set_corner_radius_all(2)
	health_bar.add_theme_stylebox_override("background", StyleBoxFlat.new())
	var health_bg = health_bar.get_theme_stylebox("background") as StyleBoxFlat
	health_bg.bg_color = Color(0.1, 0.1, 0.1)
	health_bg.set_corner_radius_all(2)
	vbox.add_child(health_bar)

	var hbox = HBoxContainer.new()
	hbox.name = "HBoxContainer"
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 20)
	vbox.add_child(hbox)

	coins_label = HBoxContainer.new()
	coins_label.name = "CoinsLabel"
	coins_label.add_theme_constant_override("separation", 5)
	var coin_icon = TextureRect.new()
	coin_icon.texture = coin_logo
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.custom_minimum_size = Vector2(16, 16)
	coins_label.add_child(coin_icon)
	var coin_text = Label.new()
	coin_text.name = "CoinText"
	coin_text.text = str(coins_collected_this_run)
	coin_text.add_theme_font_size_override("font_size", 16)
	coins_label.add_child(coin_text)
	hbox.add_child(coins_label)

	kills_label = HBoxContainer.new()
	kills_label.name = "KillsLabel"
	kills_label.add_theme_constant_override("separation", 5)
	var kills_text_prefix = Label.new()
	kills_text_prefix.text = "Kills:"
	kills_text_prefix.add_theme_font_size_override("font_size", 16)
	kills_label.add_child(kills_text_prefix)
	var kills_text = Label.new()
	kills_text.name = "KillsText"
	kills_text.text = str(ghost_kills_this_run + skeleton_kills_this_run)
	kills_text.add_theme_font_size_override("font_size", 16)
	kills_label.add_child(kills_text)
	hbox.add_child(kills_label)

	timer_label = Label.new()
	timer_label.name = "TimerLabel"
	timer_label.text = "Time: 0:00"
	timer_label.add_theme_font_size_override("font_size", 16)
	timer_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hbox.add_child(timer_label)

	# Add FloatingCombatTextManager
	var fct_manager = preload("res://FloatingCombatTextManager.gd").new()
	fct_manager.name = "FloatingCombatTextManager"
	fct_manager.set_canvas_layer(ui_instance)
	ui_instance.add_child(fct_manager)

func _add_ui_deferred():
	if ui_instance:
		get_tree().root.add_child(ui_instance)
		update_ui()

func update_ui():
	if ui_instance and player_stats:
		if health_bar:
			health_bar.value = player_stats.current_health
			health_bar.max_value = player_stats.max_health
			if player_stats.current_health != last_health:
				print("Health bar updated: ", player_stats.current_health, "/", player_stats.max_health)
				last_health = player_stats.current_health
		if experience_bar:
			experience_bar.value = current_exp
			experience_bar.max_value = exp_to_next_level
		if coins_label:
			var coin_text = coins_label.get_node("CoinText")
			if coin_text:
				coin_text.text = str(coins_collected_this_run)
		if kills_label:
			var kills_text = kills_label.get_node("KillsText")
			if kills_text:
				kills_text.text = str(ghost_kills_this_run + skeleton_kills_this_run)
		if timer_label:
			var minutes = int(survival_time / 60)
			var seconds = int(survival_time) % 60
			timer_label.text = "Time: " + str(minutes) + ":" + str(seconds).pad_zeros(2)
		if level_label:
			level_label.text = "Lvl " + str(current_level)

func update_health(_new_health: float):
	if player_stats:
		update_ui()
		if player_stats.current_health != last_health:
			print("Health updated via GameState: ", player_stats.current_health, "/", player_stats.max_health)

func add_coins(amount: int):
	if player_stats:
		player_stats.add_coins(amount)
		coins_collected_this_run += amount
		print("Added coin: coins_collected_this_run now ", coins_collected_this_run)
		update_ui()

func add_exp(amount: int):
	current_exp += amount
	while current_exp >= exp_to_next_level:
		current_exp -= exp_to_next_level
		current_level += 1
		exp_to_next_level = 10 * current_level
		emit_signal("level_up", current_level)
	update_ui()
	print("Added ", amount, " experience. New Level: ", current_level, " Exp: ", current_exp, "/", exp_to_next_level)

func reset_on_death():
	current_level = 1
	current_exp = 0
	exp_to_next_level = 10
	coins_collected_this_run = 0
	timer_active = false
	survival_time = 0.0
	ghost_kills_this_run = 0
	skeleton_kills_this_run = 0
	rejects_remaining = 2  # Reset rejects to 2 at the start of a new run
	# Reset unlocked attacks to initial state
	unlocked_attacks = {
		"MeleeAttack": true,  # Unlocked by default
		"SpearThrow": false,  # Locked by default
		"SpikesAttack": false  # Locked by default (replaced GarlicAttack)
	}
	Quests.reset_single_run_quests()
	update_ui()
	print("Player died. Reset to Level 1 with 0 experience. coins_collected_this_run reset to ", coins_collected_this_run)

func show_ui():
	var current_scene = get_tree().current_scene
	if not ui_instance and current_scene and current_scene.name != "MainMenu":
		create_hud()
		call_deferred("_add_ui_deferred")
		timer_active = true
		current_game_mode = GameMode.PLAYING

func hide_ui():
	if ui_instance:
		ui_instance.queue_free()
		ui_instance = null
		health_bar = null
		experience_bar = null
		coins_label = null
		kills_label = null
		timer_label = null
		level_label = null

func save_game():
	var save_data = {
		"coins": player_stats.coins  # Only save coins
	}
	var save_file = FileAccess.open("user://savegame.json", FileAccess.WRITE)
	if save_file:
		save_file.store_string(JSON.stringify(save_data, "  "))
		save_file.close()
		print("Game saved successfully")
	else:
		print("Error: Failed to save game")

func load_game():
	if FileAccess.file_exists("user://savegame.json"):
		var save_file = FileAccess.open("user://savegame.json", FileAccess.READ)
		if save_file:
			var json = JSON.new()
			var error = json.parse(save_file.get_as_text())
			save_file.close()
			if error == OK:
				var save_data = json.data
				player_stats.coins = save_data.get("coins", 0)
				print("Game loaded successfully with coins: ", player_stats.coins)
			else:
				print("Error: Failed to parse save file - ", error)
		else:
			print("Error: Failed to open save file")
	else:
		print("No save file found, creating new save with 0 coins")
		player_stats.coins = 0
		save_game()
