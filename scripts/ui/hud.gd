extends CanvasLayer

@onready var charge_label: Label = $MarginContainer/VBoxCharge/ChargeLabel
@onready var charge_bar: ProgressBar = $MarginContainer/VBoxCharge/ChargeBar
@onready var stress_label: Label = $MarginContainer/VBoxCharge/StressLabel
@onready var stress_bar: ProgressBar = $MarginContainer/VBoxCharge/StressBar
@onready var timer_label: Label = $MarginContainer/VBoxCharge/TimerLabel
@onready var mission_container: VBoxContainer = $MissionPanel/VBoxMissions
@onready var interact_label: Label = $InteractPrompt
@onready var escape_label: Label = $EscapeNotification
@onready var game_over_panel: PanelContainer = $GameOverPanel
@onready var game_over_label: Label = $GameOverPanel/VBoxGameOver/GameOverLabel
@onready var death_cause_label: Label = $GameOverPanel/VBoxGameOver/DeathCauseLabel
@onready var menu_button: Button = $GameOverPanel/VBoxGameOver/MenuButton

var interact_prompt_visible: bool = false


func _ready() -> void:
	layer = 95

	var game_mgr: Node = get_node_or_null("/root/GameManager")
	if game_mgr:
		if game_mgr.has_signal("game_state_changed"):
			game_mgr.game_state_changed.connect(_on_game_state_changed)
		if game_mgr.has_signal("player_died"):
			game_mgr.player_died.connect(_on_player_died)

	var mission_mgr: Node = get_node_or_null("/root/MissionManager")
	if mission_mgr:
		if mission_mgr.has_signal("mission_started"):
			mission_mgr.mission_started.connect(_on_mission_started)
		if mission_mgr.has_signal("mission_progress_updated"):
			mission_mgr.mission_progress_updated.connect(_on_mission_progress)
		if mission_mgr.has_signal("mission_completed"):
			mission_mgr.mission_completed.connect(_on_mission_completed)

	if game_over_panel:
		game_over_panel.visible = false
	if menu_button:
		menu_button.pressed.connect(_on_menu_pressed)
	if escape_label:
		escape_label.visible = false
	if interact_label:
		interact_label.visible = false

	_connect_to_flash.call_deferred()


func _process(delta: float) -> void:
	_update_interact_prompt()
	_update_timer()
	_update_stress()


func _update_timer() -> void:
	if not timer_label:
		return
	var game_mgr: Node = get_node_or_null("/root/GameManager")
	if game_mgr and game_mgr.current_state == game_mgr.GameState.PLAYING:
		var t: float = game_mgr.game_time
		var minutes: int = int(t) / 60
		var seconds: int = int(t) % 60
		timer_label.text = "%02d:%02d" % [minutes, seconds]


func _update_stress() -> void:
	if not stress_bar or not stress_label:
		return
	var darkness: Node = get_node_or_null("/root/DarknessSystem")
	if darkness and darkness.is_active:
		var ratio: float = clampf(darkness.darkness_timer / 60.0, 0.0, 1.0)
		stress_bar.value = ratio * 100.0
		stress_label.text = "STRESS: %d%%" % int(ratio * 100)
	else:
		stress_bar.value = 0.0
		stress_label.text = "STRESS: 0%"


func show_escape_notification() -> void:
	if escape_label:
		escape_label.visible = true
		escape_label.text = "!!! EXIT UNLOCKED — FIND THE DOOR !!!"
		var tween := create_tween()
		tween.tween_property(escape_label, "modulate:a", 0.3, 0.5).from(1.0)
		tween.tween_property(escape_label, "modulate:a", 1.0, 0.5)


func _connect_to_flash() -> void:
	await get_tree().process_frame
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	for player: Node in players:
		var flash: Node = player.find_child("FlashLight", true, false)
		if flash and flash.has_signal("charges_changed"):
			flash.charges_changed.connect(_on_charges_changed)
			if "current_charges" in flash and "max_charges" in flash:
				_on_charges_changed(flash.current_charges, flash.max_charges)


func _on_charges_changed(current: int, maximum: int) -> void:
	if charge_label:
		charge_label.text = "FLASH: " + str(current) + "/" + str(maximum)
	if charge_bar:
		charge_bar.max_value = maximum
		charge_bar.value = current


func _on_mission_started(_mission_id: String) -> void:
	_refresh_missions()


func _on_mission_progress(_mission_id: String, _current: int, _total: int) -> void:
	_refresh_missions()


func _on_mission_completed(_mission_id: String) -> void:
	_refresh_missions()


func _refresh_missions() -> void:
	if not mission_container:
		return
	for child: Node in mission_container.get_children():
		child.queue_free()

	var mission_mgr: Node = get_node_or_null("/root/MissionManager")
	if not mission_mgr or not mission_mgr.has_method("get_mission_status"):
		return

	var missions: Array[Dictionary] = mission_mgr.get_mission_status()
	for m: Dictionary in missions:
		var label := Label.new()
		var status: String
		if m.complete:
			status = "[X] " + m.name
			label.modulate = Color(0.3, 1.0, 0.3, 0.8)
		else:
			status = "[ ] " + m.name + " " + str(m.current) + "/" + str(m.total)
			label.modulate = Color(1.0, 1.0, 1.0, 0.9)
		label.text = status
		label.add_theme_font_size_override("font_size", 12)
		mission_container.add_child(label)


func _on_game_state_changed(_new_state: int) -> void:
	pass


func _on_player_died(cause: String) -> void:
	if game_over_panel:
		game_over_panel.visible = true
	if game_over_label:
		game_over_label.text = "GAME OVER"
	if death_cause_label:
		death_cause_label.text = cause
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _update_interact_prompt() -> void:
	if not interact_label:
		return
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.size() == 0:
		interact_label.visible = false
		return

	var player: Node3D = players[0] as Node3D
	var camera: Camera3D = player.find_child("Camera3D", true, false) as Camera3D
	if not camera:
		camera = player.find_child("Camera", true, false) as Camera3D
	if not camera:
		interact_label.visible = false
		return

	var space_state: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var from: Vector3 = camera.global_position
	var to: Vector3 = from + (-camera.global_transform.basis.z) * 3.0

	var query := PhysicsRayQueryParameters3D.create(from, to)
	var result: Dictionary = space_state.intersect_ray(query)

	if result and result.collider:
		var node: Node = result.collider
		var interactable_found: Node = null
		while node:
			if node.has_method("try_interact"):
				interactable_found = node
				break
			if node.has_method("get_prompt"):
				interactable_found = node
				break
			node = node.get_parent()

		if interactable_found:
			if interactable_found.has_method("has_been_used") and interactable_found.has_been_used:
				interact_label.visible = false
				return
			interact_label.visible = true
			if interactable_found.has_method("get_prompt"):
				interact_label.text = interactable_found.get_prompt()
			elif "interaction_prompt" in interactable_found:
				interact_label.text = interactable_found.interaction_prompt
			if Input.is_action_just_pressed("interact"):
				if interactable_found.has_method("try_interact"):
					interactable_found.try_interact(player)
			return

	interact_label.visible = false


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
