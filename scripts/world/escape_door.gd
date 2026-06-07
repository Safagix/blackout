extends Area3D

@export var interaction_range: float = 3.0
@export var is_unlocked: bool = false

signal player_escaped()

@onready var indicator_light: OmniLight3D = $IndicatorLight if has_node("IndicatorLight") else null
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var escape_prompt: String = "Find the key — missions incomplete"


func _ready() -> void:
	add_to_group("escape_door")
	body_entered.connect(_on_body_entered)
	_update_indicator()


func unlock() -> void:
	is_unlocked = true
	escape_prompt = "Press E — ESCAPE!"
	_update_indicator()
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("play_sfx"):
		audio.play_sfx("door_open", global_position)


func _update_indicator() -> void:
	if indicator_light:
		if is_unlocked:
			indicator_light.light_color = Color.GREEN
			indicator_light.light_energy = 2.0
		else:
			indicator_light.light_color = Color.RED
			indicator_light.light_energy = 0.8


func _on_body_entered(body: Node3D) -> void:
	if not is_unlocked:
		return
	if not body.is_in_group("player"):
		return
	player_escaped.emit()
	var game_mgr: Node = get_node_or_null("/root/GameManager")
	if game_mgr and game_mgr.has_method("_on_player_escaped"):
		game_mgr._on_player_escaped()


func get_prompt() -> String:
	return escape_prompt


func get_unlocked() -> bool:
	return is_unlocked
