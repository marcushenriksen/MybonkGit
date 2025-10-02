# FloatingCombatTextManager.gd
extends Node
class_name FloatingCombatTextManager

static var instance: FloatingCombatTextManager = null
var canvas_layer: CanvasLayer = null

func _ready():
	if instance == null:
		instance = self
	else:
		queue_free()
		return
	
	# Connect to GameState signals
	GameState.connect("player_damaged", Callable(self, "_on_player_damaged"))
	GameState.connect("enemy_damaged", Callable(self, "_on_enemy_damaged"))

func set_canvas_layer(layer: CanvasLayer):
	canvas_layer = layer

func spawn_fct(damage: float, position: Vector3, is_player: bool = false):
	# Create the FCT label in 3D space using Label3D
	var fct_label = Label3D.new()
	fct_label.text = str(int(damage))
	fct_label.modulate = Color(1, 0, 0) if !is_player else Color(1, 1, 1)  # Red for enemies, white for player
	fct_label.pixel_size = 0.01  # Adjust size for visibility
	fct_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED  # Always face the camera
	fct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fct_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Add to the scene root (3D space) before setting position
	get_tree().current_scene.add_child(fct_label)
	
	# Now set the position (after adding to the scene tree)
	var start_position = position + Vector3(0, 1.0, 0)  # Slightly above the entity
	fct_label.global_position = start_position
	
	# Animate: Float upward and fade out
	var tween = fct_label.create_tween()
	tween.tween_property(fct_label, "global_position:y", start_position.y + 1.0, 1.0)
	tween.parallel().tween_property(fct_label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(fct_label.queue_free)

func _on_player_damaged(amount: float, position: Vector3):
	spawn_fct(amount, position, true)

func _on_enemy_damaged(amount: float, position: Vector3):
	spawn_fct(amount, position, false)
