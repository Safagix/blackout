extends Control

@onready var title_label: Label = $VBoxContainer/TitleLabel
@onready var time_label: Label = $VBoxContainer/TimeLabel
@onready var missions_label: Label = $VBoxContainer/MissionsLabel
@onready var menu_button: Button = $VBoxContainer/MenuButton
@onready var quit_button: Button = $VBoxContainer/QuitButton

var survived_time: float = 0.0
var missions_completed: int = 0
var total_missions: int = 0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu_button.pressed.connect(_on_menu_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	var minutes: int = int(survived_time) / 60
	var seconds: int = int(survived_time) % 60
	time_label.text = "Time survived: %02d:%02d" % [minutes, seconds]
	missions_label.text = "Missions: %d/%d" % [missions_completed, total_missions]

	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("play_sfx"):
		audio.play_sfx("game_win")
	if audio and audio.has_method("play_ambient"):
		audio.stop_ambient()


func setup(survived: float, completed: int, total: int) -> void:
	survived_time = survived
	missions_completed = completed
	total_missions = total


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
