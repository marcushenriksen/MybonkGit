# DeathPopup.gd
extends CanvasLayer

var coins_label: Label
var timer_label: Label
var kills_label: Label
var quests_label: Label  # New label for completed quests
var continue_button: Button
var coins_collected: int = 0

func _init(coins: int):
	coins_collected = coins

func _ready():
	# Set the CanvasLayer to a higher layer to ensure it renders above the HUD
	layer = 1

	# Ensure the mouse mode is set to visible
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# Create the root Control to cover the full screen with a semi-transparent background
	var root_control = Control.new()
	root_control.name = "RootControl"
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	root_control.add_theme_stylebox_override("panel", StyleBoxFlat.new())
	var root_style = root_control.get_theme_stylebox("panel") as StyleBoxFlat
	root_style.bg_color = Color(0, 0, 0, 0.5)  # Semi-transparent black background
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Allow mouse events to pass through
	add_child(root_control)

	# Create a PanelContainer as the background
	var background_panel = PanelContainer.new()
	background_panel.name = "BackgroundPanel"
	background_panel.custom_minimum_size = Vector2(400, 400)  # Increased height to ensure space for all labels
	background_panel.add_theme_stylebox_override("panel", StyleBoxFlat.new())
	var style = background_panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = Color("0a2d1a")  # Dark green background
	style.set_border_width_all(2)
	style.border_color = Color("4a7c4a")  # Light green border
	style.set_corner_radius_all(8)
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	style.content_margin_left = 10
	style.content_margin_right = 10
	background_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Allow mouse events to pass through
	root_control.add_child(background_panel)

	# Manually center the panel by calculating the viewport size
	var viewport_size = get_viewport().get_visible_rect().size
	var panel_size = background_panel.custom_minimum_size
	background_panel.position = (viewport_size - panel_size) / 2

	# Create a VBoxContainer for the content
	var popup_content = VBoxContainer.new()
	popup_content.name = "PopupContent"
	popup_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	popup_content.add_theme_constant_override("separation", 20)
	popup_content.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Allow mouse events to pass through
	background_panel.add_child(popup_content)

	# Create a Label for the coins collected
	coins_label = Label.new()
	coins_label.name = "CoinsLabel"
	coins_label.text = "Coins Collected This Run: " + str(coins_collected)
	coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coins_label.add_theme_font_size_override("font_size", 24)
	popup_content.add_child(coins_label)

	# Create a Label for the survival time
	timer_label = Label.new()
	timer_label.name = "TimerLabel"
	var minutes = int(GameState.survival_time / 60)
	var seconds = int(GameState.survival_time) % 60
	timer_label.text = "You survived for " + str(minutes) + ":" + str(seconds).pad_zeros(2)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.add_theme_font_size_override("font_size", 20)
	popup_content.add_child(timer_label)

	# Create a Label for the total kills
	kills_label = Label.new()
	kills_label.name = "KillsLabel"
	var total_kills = GameState.ghost_kills_this_run + GameState.skeleton_kills_this_run
	kills_label.text = "You killed " + str(total_kills) + " enemies this attempt."
	kills_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kills_label.add_theme_font_size_override("font_size", 20)
	popup_content.add_child(kills_label)

	# Create a Label for completed quests
	quests_label = Label.new()
	quests_label.name = "QuestsLabel"
	var completed_quests = Quests.get_completed_quests_this_run()
	print("Completed quests in DeathPopup: ", completed_quests)  # Debug print
	if completed_quests.size() > 0:
		var quest_text = "You completed quest(s):\n"
		for quest in completed_quests:
			quest_text += quest + "\n"
		quests_label.text = quest_text
		quests_label.visible = true  # Ensure the label is visible
	else:
		quests_label.text = ""  # Hide the label if no quests were completed
		quests_label.visible = false  # Explicitly hide if no quests
	quests_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quests_label.add_theme_font_size_override("font_size", 20)
	popup_content.add_child(quests_label)

	# Create a Continue Button
	continue_button = Button.new()
	continue_button.name = "ContinueButton"
	continue_button.text = "Continue"
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_button.add_theme_font_size_override("font_size", 20)
	continue_button.connect("pressed", Callable(self, "_on_continue_button_pressed"))
	popup_content.add_child(continue_button)

	print("DeathPopup created programmatically with coins collected: ", coins_collected)
	print("Continue button connected: ", continue_button.is_connected("pressed", Callable(self, "_on_continue_button_pressed")))

func _on_continue_button_pressed():
	print("Continue button pressed")
	# Add coins collected during the run to the total
	PlayerStats.add_coins(GameState.coins_collected_this_run)
	
	# Reset temporary stats
	PlayerStats.reset_temporary_stats()
	GameState.reset_on_death()  # Reset stats, but game mode is already GAME_OVER
	Quests.reset_single_run_quests()
	print("Player died. Reset to Level 1 with 0 experience. coins_collected_this_run reset to 0")
	
	# Save and transition to main menu
	GameState.save_game()
	# Remove the DeathPopup before transitioning
	queue_free()
	# Transition to MAIN_MENU state
	GameState.current_game_mode = GameState.GameMode.MAIN_MENU
	print("Game mode set to: ", GameState.GameMode.keys()[GameState.current_game_mode])
	get_tree().change_scene_to_file("res://MainMenu.tscn")
