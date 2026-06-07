extends Node

signal game_state_changed(new_state: GameState)
signal player_died(cause: String)
signal player_won()

enum GameState {
	MENU,
	PLAYING,
	PAUSED,
	GAME_OVER_DEATH,
	GAME_OVER_WIN,
}

var current_state: GameState = GameState.MENU
var player_node: CharacterBody3D = null
var game_time: float = 0.0
var missions_completed_count: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if current_state == GameState.PLAYING:
		game_time += delta


func start_game() -> void:
	current_state = GameState.PLAYING
	game_time = 0.0
	missions_completed_count = 0
	game_state_changed.emit(current_state)

	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player_node = players[0] as CharacterBody3D

	var darkness: Node = get_node_or_null("/root/DarknessSystem")
	if darkness and darkness.has_method("start") and player_node:
		darkness.start(player_node)

	var missions: Node = get_node_or_null("/root/MissionManager")
	if missions and missions.has_method("start_new_game"):
		missions.start_new_game()

	_connect_flash_to_monsters()

	if darkness and darkness.has_signal("player_died_from_darkness"):
		if not darkness.player_died_from_darkness.is_connected(_on_player_died_darkness):
			darkness.player_died_from_darkness.connect(_on_player_died_darkness)

	if missions and missions.has_signal("all_missions_complete"):
		if not missions.all_missions_complete.is_connected(_on_all_missions_complete):
			missions.all_missions_complete.connect(_on_all_missions_complete)

	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("play_ambient"):
		audio.play_ambient("ambient_spooky")

	print("[GameManager] Game started!")


func _on_all_missions_complete() -> void:
	print("[GameManager] All missions complete! Unlocking escape door...")

	var escape_doors: Array[Node] = get_tree().get_nodes_in_group("escape_door")
	for door: Node in escape_doors:
		if door.has_method("unlock"):
			door.unlock()

	var hud: Node = get_tree().current_scene.find_child("HUD", true, false)
	if hud and hud.has_method("show_escape_notification"):
		hud.show_escape_notification()

	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("play_sfx"):
		audio.play_sfx("door_open")
	if audio and audio.has_method("stop_ambient"):
		audio.stop_ambient()
	if audio and audio.has_method("play_ambient"):
		audio.play_ambient("ambient_hunt")


func _on_player_escaped() -> void:
	if current_state != GameState.PLAYING:
		return
	current_state = GameState.GAME_OVER_WIN
	game_state_changed.emit(current_state)
	player_won.emit()

	var darkness: Node = get_node_or_null("/root/DarknessSystem")
	if darkness and darkness.has_method("stop"):
		darkness.stop()

	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("stop_ambient"):
		audio.stop_ambient()

	_save_stats()

	var missions: Node = get_node_or_null("/root/MissionManager")
	var completed: int = 0
	var total: int = 0
	if missions and missions.has_method("get_mission_status"):
		var status: Array[Dictionary] = missions.get_mission_status()
		total = status.size()
		for s: Dictionary in status:
			if s.complete:
				completed += 1

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/ui/end_screen.tscn")
	await get_tree().process_frame

	var end_screen: Node = get_tree().current_scene
	if end_screen and end_screen.has_method("setup"):
		end_screen.setup(game_time, completed, total)

	print("[GameManager] PLAYER ESCAPED! Time: ", snappedf(game_time, 0.1), "s")


func on_player_caught(_player: Node3D) -> void:
	_game_over("Caught by El Sin Cara")


func _on_player_died_darkness() -> void:
	_game_over("Consumed by darkness")


func _game_over(cause: String) -> void:
	if current_state != GameState.PLAYING:
		return

	current_state = GameState.GAME_OVER_DEATH
	game_state_changed.emit(current_state)
	player_died.emit(cause)

	var darkness: Node = get_node_or_null("/root/DarknessSystem")
	if darkness and darkness.has_method("stop"):
		darkness.stop()

	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("play_sfx"):
		audio.play_sfx("game_over")
	if audio and audio.has_method("play_sfx"):
		audio.play_sfx("jumpscare")
	if audio and audio.has_method("stop_ambient"):
		audio.stop_ambient()

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	print("[GameManager] GAME OVER: ", cause)
	print("[GameManager] Survived: ", snappedf(game_time, 0.1), "s")


func _save_stats() -> void:
	var file := FileAccess.open("user://stats.json", FileAccess.WRITE)
	if file:
		var data: Dictionary = {
			"survived_time": game_time,
			"timestamp": Time.get_unix_time_from_system(),
		}
		file.store_string(JSON.stringify(data))


func _connect_flash_to_monsters() -> void:
	if not player_node:
		return

	var flash: Node = player_node.find_child("FlashLight", true, false)
	if not flash or not flash.has_signal("flash_fired"):
		return

	var monsters: Array[Node] = get_tree().get_nodes_in_group("monster")
	for monster: Node in monsters:
		if monster.has_method("on_flash_received"):
			if not flash.flash_fired.is_connected(monster.on_flash_received):
				flash.flash_fired.connect(monster.on_flash_received)
