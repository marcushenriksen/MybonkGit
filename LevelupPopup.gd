# LevelUpPopup.gd
extends CanvasLayer

# Attack data structure
class AttackData:
	var name: String
	var key: String  # Key used in GameState.unlocked_attacks and AttackManager
	var icon: Texture
	var description: String
	var unlocked: bool

# List of all possible attacks
var all_attacks: Array[AttackData] = []

# Data passed from GameState
var new_level: int
var rejects_remaining: int

func _init(_new_level: int, _rejects_remaining: int):
	new_level = _new_level
	rejects_remaining = _rejects_remaining

	# Define all possible attacks with their corresponding keys
	var melee_attack = AttackData.new()
	melee_attack.name = "Melee Attack"
	melee_attack.key = "MeleeAttack"
	melee_attack.icon = preload("res://icons/melee_icon.png")
	melee_attack.description = "Performs a melee attack, dealing 10 base damage."
	melee_attack.unlocked = GameState.unlocked_attacks.get("MeleeAttack", false)
	all_attacks.append(melee_attack)

	var spear_throw = AttackData.new()
	spear_throw.name = "Spear Throw"
	spear_throw.key = "SpearThrow"
	spear_throw.icon = preload("res://icons/spear_icon.png")
	spear_throw.description = "Throws a spear at the nearest target, dealing 15 base damage."
	spear_throw.unlocked = GameState.unlocked_attacks.get("SpearThrow", false)
	all_attacks.append(spear_throw)

	var spikes_attack = AttackData.new()
	spikes_attack.name = "Spikes Attack"
	spikes_attack.key = "SpikesAttack"
	spikes_attack.icon = preload("res://icons/spikes_icon.png")
	spikes_attack.description = "Deploys spikes around you, dealing 8 base damage per second to enemies in the area."
	spikes_attack.unlocked = GameState.unlocked_attacks.get("SpikesAttack", false)
	all_attacks.append(spikes_attack)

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

	# Create a CenterContainer to ensure the panel is centered
	var center_container = CenterContainer.new()
	center_container.name = "CenterContainer"
	center_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	root_control.add_child(center_container)

	# Create a PanelContainer as the background
	var background_panel = PanelContainer.new()
	background_panel.name = "BackgroundPanel"
	# Set a minimum size to ensure the panel can fit all content
	background_panel.custom_minimum_size = Vector2(600, 400)  # Increased size to fit content
	# Style the panel
	background_panel.add_theme_stylebox_override("panel", StyleBoxFlat.new())
	var style = background_panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = Color("0a2d1a")  # Dark green background
	style.set_border_width_all(2)
	style.border_color = Color("4a7c4a")  # Light green border
	style.set_corner_radius_all(8)
	center_container.add_child(background_panel)

	# Add a MarginContainer to provide padding around the content
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	background_panel.add_child(margin)

	# Create a VBoxContainer for the content (vertical list)
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	# Add header
	var header_label = Label.new()
	header_label.text = "Level Up! (Level " + str(new_level) + ")"
	header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_label.add_theme_font_size_override("font_size", 24)
	vbox.add_child(header_label)

	# Select 3 random attacks that are not yet unlocked
	var available_attacks: Array[AttackData] = []
	for attack in all_attacks:
		if not attack.unlocked:
			available_attacks.append(attack)

	# Shuffle and select up to 3 attacks
	available_attacks.shuffle()
	var selected_attacks = available_attacks.slice(0, min(3, available_attacks.size()))

	if selected_attacks.size() > 0:
		# Create a button for each selected attack
		for attack in selected_attacks:
			var attack_button = Button.new()
			attack_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # Expand to fit content
			attack_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			attack_button.custom_minimum_size = Vector2(0, 80)  # Increased height to fit wrapped text
			attack_button.mouse_filter = Control.MOUSE_FILTER_STOP  # Ensure the button receives mouse input

			# Create a MarginContainer to add padding inside the button
			var button_margin = MarginContainer.new()
			button_margin.add_theme_constant_override("margin_left", 10)
			button_margin.add_theme_constant_override("margin_right", 10)
			button_margin.add_theme_constant_override("margin_top", 5)
			button_margin.add_theme_constant_override("margin_bottom", 5)
			attack_button.add_child(button_margin)

			# Create an HBoxContainer to layout the icon and text
			var hbox = HBoxContainer.new()
			hbox.add_theme_constant_override("separation", 10)
			hbox.alignment = BoxContainer.ALIGNMENT_CENTER
			hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			button_margin.add_child(hbox)

			# Add the icon on the left
			var icon_rect = TextureRect.new()
			icon_rect.texture = attack.icon
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.custom_minimum_size = Vector2(48, 48)
			hbox.add_child(icon_rect)

			# Create a VBoxContainer for the text to separate the title and description
			var text_vbox = VBoxContainer.new()
			text_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
			# Set a smaller width to ensure text fits within the button
			text_vbox.custom_minimum_size = Vector2(450, 0)  # Adjusted width to fit within panel
			hbox.add_child(text_vbox)

			# Add the attack name (title), centered
			var title_label = Label.new()
			title_label.text = attack.name
			title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			title_label.add_theme_font_size_override("font_size", 16)
			text_vbox.add_child(title_label)

			# Add the description, left-aligned, with wrapping
			var desc_label = Label.new()
			desc_label.text = attack.description
			desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			desc_label.add_theme_font_size_override("font_size", 14)
			desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD  # Enable word wrapping
			desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			text_vbox.add_child(desc_label)

			# Connect the button to unlock the attack
			var error = attack_button.connect("pressed", Callable(self, "_on_attack_button_pressed").bind(attack.key))
			if error == OK:
				print("Successfully connected 'pressed' signal for attack button: ", attack.name)
			else:
				print("Failed to connect 'pressed' signal for attack button: ", attack.name, " Error: ", error)
			vbox.add_child(attack_button)
	else:
		# If no new attacks are available, show a message
		var message_label = Label.new()
		message_label.text = "No new abilities to unlock at this level."
		message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		message_label.add_theme_font_size_override("font_size", 16)
		vbox.add_child(message_label)

	# Add a spacer to push the "Reject All" button to the bottom
	var spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	# Add "Reject All" button if rejects are available
	if rejects_remaining > 0:
		var reject_button = Button.new()
		reject_button.text = "Reject All(" + str(rejects_remaining) + ")"
		reject_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		reject_button.add_theme_font_size_override("font_size", 16)
		reject_button.mouse_filter = Control.MOUSE_FILTER_STOP  # Ensure the button receives mouse input
		reject_button.connect("pressed", Callable(self, "_on_reject_all_pressed"))
		vbox.add_child(reject_button)
	else:
		# If no rejects are available, show a continue button
		var continue_button = Button.new()
		continue_button.text = "Continue"
		continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		continue_button.mouse_filter = Control.MOUSE_FILTER_STOP  # Ensure the button receives mouse input
		continue_button.connect("pressed", Callable(self, "_on_continue_pressed"))
		vbox.add_child(continue_button)

	# Force a layout update to ensure centering
	await get_tree().process_frame
	center_container.queue_redraw()
	print("LevelUpPopup created with size: ", background_panel.size, " at position: ", background_panel.position)

func _on_attack_button_pressed(attack_key: String):
	# Unlock the selected attack
	GameState.unlocked_attacks[attack_key] = true
	print(attack_key, " unlocked!")

	# Update AttackManager to include the newly unlocked attack
	var attack_manager = get_tree().root.get_node_or_null("/root/Level/Player/AttackManager")
	if attack_manager:
		attack_manager.add_unlocked_attack(attack_key)
	else:
		print("Error: AttackManager not found when trying to unlock ", attack_key)

	# Resume the game
	_on_continue_pressed()

func _on_reject_all_pressed():
	# Decrement the number of remaining rejects
	GameState.rejects_remaining -= 1
	print("Rejected all abilities. Rejects remaining: ", GameState.rejects_remaining)

	# Resume the game without unlocking anything
	_on_continue_pressed()

func _on_continue_pressed():
	# Resume the game
	GameState.current_game_mode = GameState.GameMode.PLAYING
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	queue_free()  # Remove the popup
