# Attack.gd
extends Resource
class_name Attack

# Reference to the player
var player: CharacterBody3D = null

# Reference to the animation player
var animation_player: AnimationPlayer = null

# Attack properties
var attack_name: String = "Default Attack"
var cooldown: float = 1.0
var damage: float = 10.0
var hitbox_size: Vector3 = Vector3(1.0, 1.0, 1.0)
var effect_position: Vector3 = Vector3(0, 0.5, 1.0)
var effect_scale: Vector2 = Vector2(1.0, 1.0)

# Virtual function to be overridden by child classes
func execute(area_size: float) -> void:
	pass

# Virtual function to handle hit detection
func _on_hitbox_body_entered(body: Node, attack_damage: float, hitbox: Area3D, effect_name: String) -> void:
	pass
