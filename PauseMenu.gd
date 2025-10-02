# PauseMenu.gd
extends CanvasLayer

var continue_button: Button
var quit_button: Button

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
	background_panel.custom_minimum_size = Vector2(300, 200)  # Smaller panel for pause menu
	background_panel.add_theme_stylebox_override("panel", StyleBoxFlat.new())
	var style = background_panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = Color("0a2d1a")  # Dark green background (matches DeathPopup)
	style.set_border_width_all(2)
	style.border_color = Color("4a7c4a")  # Light green border (matches DeathPopup)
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
	var menu_content = VBoxContainer.new()
	menu_content.name = "MenuContent"
	menu_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	menu_content.add_theme_constant_override("separation", 20)
	menu_content.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Allow mouse events to pass through
	background_panel.add_child(menu_content)

	# Create a Label for the title
	var title_label = Label.new()
	title_label.name = "TitleLabel"
	title_label.text = "Paused"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 24)
	menu_content.add_child(title_label)

	# Create a Continue Button
	continue_button = Button.new()
	continue_button.name = "ContinueButton"
	continue_button.text = "Continue"
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_button.add_theme_font_size_override("font_size", 20)
	continue_button.connect("pressed", Callable(self, "_on_continue_button_pressed"))
	menu_content.add_child(continue_button)

	# Create a Quit Run Button
	quit_button = Button.new()
	quit_button.name = "QuitButton"
	quit_button.text = "Quit Run"
	quit_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit_button.add_theme_font_size_override("font_size", 20)
	quit_button.connect("pressed", Callable(self, "_on_quit_button_pressed"))
	menu_content.add_child(quit_button)

func _on_continue_button_pressed():
	# Resume the game
	GameState.current_game_mode = GameState.GameMode.PLAYING
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	queue_free()  # Remove the pause menu

func _on_quit_button_pressed():
	# End the run and return to the main menu
	PlayerStats.reset_temporary_stats()
	GameState.reset_on_death()
	Quests.reset_single_run_quests()
	GameState.save_game()
	GameState.current_game_mode = GameState.GameMode.MAIN_MENU
	get_tree().change_scene_to_file("res://MainMenu.tscn")
	queue_free()  # Remove the pause menu
