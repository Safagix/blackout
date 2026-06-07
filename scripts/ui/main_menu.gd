extends Control

@onready var start_button: Button = $MarginContainer/VBoxContainer/StartButton
@onready var multiplayer_button: Button = $MarginContainer/VBoxContainer/MultiplayerButton
@onready var quit_button: Button = $MarginContainer/VBoxContainer/QuitButton

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if not multiplayer_button and has_node("MarginContainer/VBoxContainer/MultiplayerButton"):
		multiplayer_button = $MarginContainer/VBoxContainer/MultiplayerButton

	start_button.pressed.connect(_on_start_pressed)
	if multiplayer_button:
		multiplayer_button.pressed.connect(_on_multiplayer_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("stop_ambient"):
		audio.stop_ambient()

func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/world/game_level.tscn")

func _on_multiplayer_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/lobby.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
