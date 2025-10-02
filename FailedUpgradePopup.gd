# FailedUpgradePopup.gd
extends Control

var message_label: Label

func _init(message: String):
	message_label = Label.new()
	message_label.text = message

func _ready():
	# Set up the root Control to cover the full screen with a semi-transparent background
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	add_theme_stylebox_override("panel", StyleBoxFlat.new())
	var root_style = get_theme_stylebox("panel") as StyleBoxFlat
	root_style.bg_color = Color(0, 0, 0, 0.5)  # Semi-transparent black background

	# Create a PanelContainer as the background
	var background_panel = PanelContainer.new()
	background_panel.name = "BackgroundPanel"
	# Center the panel with a fixed size
	background_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE, 0)
	background_panel.custom_minimum_size = Vector2(400, 100)  # Fixed size for the panel
	background_panel.add_theme_stylebox_override("panel", StyleBoxFlat.new())
	var style = background_panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = Color("3b1c1c")  # Dark red background
	style.set_border_width_all(2)
	style.border_color = Color("7c4a4a")  # Light red border
	style.set_corner_radius_all(8)
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	style.content_margin_left = 10
	style.content_margin_right = 10
	add_child(background_panel)

	# Create a VBoxContainer for the content
	var popup_content = VBoxContainer.new()
	popup_content.name = "PopupContent"
	popup_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	popup_content.add_theme_constant_override("separation", 10)
	background_panel.add_child(popup_content)

	# Add the message label
	message_label.name = "MessageLabel"
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 20)
	message_label.add_theme_color_override("font_color", Color.WHITE)
	popup_content.add_child(message_label)

	# Automatically remove the popup after 3 seconds
	await get_tree().create_timer(3.0).timeout
	queue_free()
