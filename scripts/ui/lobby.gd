extends Control

@onready var host_button: Button = $VBoxContainer/HostButton
@onready var join_button: Button = $VBoxContainer/JoinButton
@onready var ip_input: LineEdit = $VBoxContainer/IPInput
@onready var status_label: Label = $VBoxContainer/StatusLabel
@onready var start_button: Button = $VBoxContainer/StartButton
@onready var back_button: Button = $VBoxContainer/BackButton

var pending_join: bool = false


func _ready() -> void:
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	start_button.pressed.connect(_on_start_pressed)
	back_button.pressed.connect(_on_back_pressed)

	start_button.visible = false
	status_label.text = ""

	var net: Node = get_node_or_null("/root/NetworkManager")
	if net:
		net.player_connected.connect(_on_player_connected)
		net.player_disconnected.connect(_on_player_disconnected)
		net.connection_failed.connect(_on_connection_failed)

	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("stop_ambient"):
		audio.stop_ambient()


func _on_host_pressed() -> void:
	var net: Node = get_node_or_null("/root/NetworkManager")
	if not net:
		status_label.text = "NetworkManager not found!"
		return

	var err: Error = net.host_game()
	if err == OK:
		var ip: String = net.get_local_ip()
		status_label.text = "HOSTING — Share this IP: " + ip + ":" + str(net.default_port)
		host_button.visible = false
		join_button.visible = false
		ip_input.visible = false
		start_button.visible = true


func _on_join_pressed() -> void:
	var ip: String = ip_input.text.strip_edges()
	if ip.is_empty():
		ip = "127.0.0.1"

	var net: Node = get_node_or_null("/root/NetworkManager")
	if not net:
		status_label.text = "NetworkManager not found!"
		return

	status_label.text = "Connecting to " + ip + "..."
	pending_join = true
	var err: Error = net.join_game(ip)
	if err != OK:
		status_label.text = "Failed to connect!"


func _on_start_pressed() -> void:
	var net: Node = get_node_or_null("/root/NetworkManager")
	if net and net.is_host():
		_load_game.rpc()
	_load_game()


@rpc("any_peer", "call_local", "reliable")
func _load_game() -> void:
	get_tree().change_scene_to_file("res://scenes/world/game_level.tscn")


func _on_back_pressed() -> void:
	var net: Node = get_node_or_null("/root/NetworkManager")
	if net:
		net.leave_game()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_player_connected(_id: int) -> void:
	var net: Node = get_node_or_null("/root/NetworkManager")
	var count: int = net.get_peer_count() if net else 0
	status_label.text = "Players connected: " + str(count)
	if pending_join:
		status_label.text = "Connected! Waiting for host..."
		pending_join = false


func _on_player_disconnected(_id: int) -> void:
	var net: Node = get_node_or_null("/root/NetworkManager")
	var count: int = net.get_peer_count() if net else 0
	status_label.text = "Players connected: " + str(count)


func _on_connection_failed(reason: String) -> void:
	status_label.text = "ERROR: " + reason
	pending_join = false
