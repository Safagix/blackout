## Monster AI — "El Sin Cara"
## Main script for the horror entity. Extends the existing ExampleEnemy pattern
## with a full state machine: PATROL → ALERT → HUNT → HUNGER

extends CharacterBody3D

enum MonsterState {
	PATROL,
	ALERT,
	HUNT,
	STUNNED,
	HUNGER
}

## Movement speeds per state
@export_group("Movement")
@export var patrol_speed: float = 2.5
@export var alert_speed: float = 3.0
@export var hunt_speed: float = 3.5
@export var hunger_speed_multiplier: float = 1.5

## Detection
@export_group("Detection")
@export var hearing_range: float = 30.0
@export var lose_sight_time: float = 5.0
@export var alert_investigation_time: float = 10.0

## Flash reaction
@export_group("Flash Reaction")
@export var stun_duration: float = 3.0
@export var quick_flash_stun: float = 1.0
@export var anger_per_charged_flash: float = 10.0
@export var anger_per_quick_flash: float = 3.0
@export var anger_decay_rate: float = 1.0
@export var stun_resistance_threshold: float = 50.0
@export var flash_immunity_threshold: float = 80.0

## Internal state
var state: MonsterState = MonsterState.PATROL
var anger_level: float = 0.0
var current_target: Node3D = null
var last_known_position: Vector3 = Vector3.ZERO
var alert_timer: float = 0.0
var stun_timer: float = 0.0
var sight_lost_timer: float = 0.0
var has_line_of_sight: bool = false

## Node references
@onready var follow_target: FollowTarget3D = $FollowTarget3D
@onready var random_target: RandomTarget3D = $RandomTarget3D
@onready var vision: SimpleVision3D = $SimpleVision3D


func _ready() -> void:
	add_to_group("monster")
	
	var noise_system: Node = get_node_or_null("/root/NoiseSystem")
	if noise_system:
		noise_system.noise_emitted.connect(_on_noise_heard)

	_load_zombie_model()
	_enter_state(MonsterState.PATROL)


func _process(delta: float) -> void:
	# Apply gravity
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	# Decay anger over time
	anger_level = maxf(0.0, anger_level - anger_decay_rate * delta)
	
	# Process current state
	match state:
		MonsterState.PATROL:
			_process_patrol(delta)
		MonsterState.ALERT:
			_process_alert(delta)
		MonsterState.HUNT:
			_process_hunt(delta)
		MonsterState.STUNNED:
			_process_stunned(delta)
		MonsterState.HUNGER:
			_process_hunger(delta)


func _enter_state(new_state: MonsterState) -> void:
	state = new_state
	_play_state_audio(MonsterState.keys()[state])
	
	match new_state:
		MonsterState.PATROL:
			follow_target.Speed = patrol_speed
			follow_target.ClearTarget()
			follow_target.SetFixedTarget(random_target.GetNextPoint())
			current_target = null
		
		MonsterState.ALERT:
			follow_target.Speed = alert_speed
			follow_target.ClearTarget()
			follow_target.SetFixedTarget(last_known_position)
			alert_timer = alert_investigation_time
		
		MonsterState.HUNT:
			follow_target.Speed = hunt_speed
			if current_target:
				follow_target.SetTarget(current_target)
			sight_lost_timer = 0.0
		
		MonsterState.STUNNED:
			follow_target.ClearTarget()
			follow_target.Speed = 0.0
		
		MonsterState.HUNGER:
			var speed: float = hunt_speed * hunger_speed_multiplier
			follow_target.Speed = speed
			if current_target:
				follow_target.SetTarget(current_target)


# ── STATE PROCESSORS ──

func _process_patrol(_delta: float) -> void:
	# Just wander. Vision system handles detection via signals.
	pass


func _process_alert(delta: float) -> void:
	alert_timer -= delta
	
	# Check if we can hear new noises
	var noise_system: Node = get_node_or_null("/root/NoiseSystem")
	if noise_system and noise_system.has_method("get_nearest_audible_noise"):
		var noise_pos: Vector3 = noise_system.get_nearest_audible_noise(global_position)
		if noise_pos != Vector3.INF:
			last_known_position = noise_pos
			follow_target.SetFixedTarget(last_known_position)
			alert_timer = alert_investigation_time
	
	# Return to patrol if investigation time expired
	if alert_timer <= 0.0:
		_enter_state(MonsterState.PATROL)


func _process_hunt(delta: float) -> void:
	if not current_target or not is_instance_valid(current_target):
		_enter_state(MonsterState.PATROL)
		return
	
	# Check if player is in extreme darkness (trigger HUNGER mode)
	var darkness_system: Node = get_node_or_null("/root/DarknessSystem")
	if darkness_system and "current_stage" in darkness_system:
		if darkness_system.current_stage >= 3:
			_enter_state(MonsterState.HUNGER)
			return
	
	# If we lose sight, track the timer
	if not has_line_of_sight:
		sight_lost_timer += delta
		if sight_lost_timer >= lose_sight_time:
			# Lost the player — go to last known position
			last_known_position = current_target.global_position
			_enter_state(MonsterState.ALERT)
	else:
		sight_lost_timer = 0.0


func _process_stunned(delta: float) -> void:
	stun_timer -= delta
	if stun_timer <= 0.0:
		# Recover from stun
		if current_target and is_instance_valid(current_target):
			last_known_position = current_target.global_position
			_enter_state(MonsterState.ALERT)
		else:
			_enter_state(MonsterState.PATROL)


func _process_hunger(_delta: float) -> void:
	if not current_target or not is_instance_valid(current_target):
		_enter_state(MonsterState.PATROL)
		return
	
	# Check if player escaped extreme darkness
	var darkness_system: Node = get_node_or_null("/root/DarknessSystem")
	if darkness_system and "current_stage" in darkness_system:
		if darkness_system.current_stage < 3:
			_enter_state(MonsterState.HUNT)
			return


# ── EVENT HANDLERS ──

func _on_noise_heard(noise_position: Vector3, noise_radius: float, _noise_source: Node) -> void:
	if state == MonsterState.STUNNED:
		return
	
	var dist: float = global_position.distance_to(noise_position)
	if dist > minf(noise_radius, hearing_range):
		return
	
	# We heard something!
	last_known_position = noise_position
	
	match state:
		MonsterState.PATROL:
			_enter_state(MonsterState.ALERT)
		MonsterState.ALERT:
			# Update investigation target
			follow_target.SetFixedTarget(noise_position)
			alert_timer = alert_investigation_time


func on_flash_received(flash_position: Vector3, is_charged: bool) -> void:
	## Called by the camera flash system when a flash fires
	if state == MonsterState.STUNNED:
		return
	
	# Check if within flash range and angle
	var dist: float = global_position.distance_to(flash_position)
	if dist > 25.0:
		return
	
	# Increase anger
	if is_charged:
		anger_level = minf(100.0, anger_level + anger_per_charged_flash)
	else:
		anger_level = minf(100.0, anger_level + anger_per_quick_flash)
	
	# Apply stun based on anger level
	if is_charged:
		if anger_level < stun_resistance_threshold:
			# Full stun
			stun_timer = stun_duration
			_enter_state(MonsterState.STUNNED)
		elif anger_level < flash_immunity_threshold:
			# Reduced stun
			stun_timer = stun_duration * 0.5
			_enter_state(MonsterState.STUNNED)
		# else: immune to stun
	else:
		# Quick flash — minor stun only if anger is low
		if anger_level < stun_resistance_threshold:
			stun_timer = quick_flash_stun
			_enter_state(MonsterState.STUNNED)


# ── VISION SIGNALS ──

func _on_simple_vision_3d_get_sight(body: Node3D) -> void:
	has_line_of_sight = true
	current_target = body
	
	if state == MonsterState.PATROL or state == MonsterState.ALERT:
		_enter_state(MonsterState.HUNT)


func _on_simple_vision_3d_lost_sight() -> void:
	has_line_of_sight = false


# ── NAVIGATION SIGNALS ──

func _on_follow_target_3d_navigation_finished() -> void:
	match state:
		MonsterState.PATROL:
			follow_target.SetFixedTarget(random_target.GetNextPoint())
		MonsterState.ALERT:
			# Arrived at investigation point — look around, then return to patrol
			alert_timer = minf(alert_timer, 3.0)


func _on_follow_target_3d_reached_target(target: Node3D) -> void:
	# Caught the player!
	if target.is_in_group("player"):
		var game_mgr: Node = get_node_or_null("/root/GameManager")
		if game_mgr and game_mgr.current_state == game_mgr.GameState.PLAYING:
			_kill_player(target)


func _kill_player(player_node: Node3D) -> void:
	print("[Monster] Caught player: ", player_node.name)
	var game_manager: Node = get_node_or_null("/root/GameManager")
	if game_manager and game_manager.has_method("on_player_caught"):
		game_manager.on_player_caught(player_node)
	_rpc_monster_kill.rpc(player_node.name)

	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("play_sfx"):
		audio.play_sfx("monster_kill", global_position)
		audio.play_sfx("death_scream")


@rpc("any_peer", "call_local", "reliable")
func _rpc_monster_kill(_player_name: String) -> void:
	pass


func _load_zombie_model() -> void:
	var zombie_paths: Array[String] = [
		"res://assets/zombie_GLTF.zip",
		"res://assets/source/zombie.fbx",
	]
	for path: String in zombie_paths:
		if not ResourceLoader.exists(path):
			continue
		var packed: PackedScene = load(path) as PackedScene
		if packed:
			var model: Node = packed.instantiate()
			var geom: Node = find_child("Geometry", true, false)
			if geom:
				geom.add_child(model)
			else:
				add_child(model)
			print("[Monster] Loaded zombie model: ", path)
			return
	push_warning("[Monster] Could not load zombie model")


func _play_state_audio(state_name: String) -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if not audio or not audio.has_method("play_monster_sound"):
		return
	audio.play_monster_sound(state_name, global_position)
