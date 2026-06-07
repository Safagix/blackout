## Darkness System — Tracks player's time in darkness and applies debuffs
## Register as autoload: DarknessSystem

extends Node

signal player_died_from_darkness()
signal darkness_stage_changed(stage: int)

## Reference to the darkness overlay shader material
var darkness_material: ShaderMaterial = null
var darkness_overlay: CanvasLayer = null

## Current darkness accumulation (seconds)
var darkness_timer: float = 0.0

## Current darkness stage (0-4)
var current_stage: int = 0

## Whether the system is active
var is_active: bool = false

## Stage thresholds (seconds)
const STAGE_1_TIME: float = 15.0  # Subtle vignette
const STAGE_2_TIME: float = 30.0  # Heavy vignette + slow
const STAGE_3_TIME: float = 45.0  # Near-blackout + hallucinations
const STAGE_4_TIME: float = 60.0  # Death

## Reference to player (set on game start)
var player: CharacterBody3D = null
var player_base_speed: float = 3.0

## Light detection — is the player currently "in light"?
var is_in_light: bool = false

## Audio hallucination timer
var hallucination_timer: float = 0.0
var hallucination_interval: float = 5.0


func _ready() -> void:
	_create_darkness_overlay()


func _process(delta: float) -> void:
	if not is_active or not player:
		return
	
	# Check if player is in light (near any light source or just used flash)
	is_in_light = _check_player_in_light()
	
	if is_in_light:
		# Gradually reduce darkness when in light
		darkness_timer = maxf(0.0, darkness_timer - delta * 3.0)
	else:
		# Accumulate darkness time
		darkness_timer += delta
	
	# Determine stage
	var new_stage: int = _calculate_stage()
	if new_stage != current_stage:
		current_stage = new_stage
		_apply_stage_effects()
		darkness_stage_changed.emit(current_stage)
	
	# Update shader
	_update_shader()
	
	# Handle hallucinations at stage 3
	if current_stage >= 3:
		hallucination_timer -= delta
		if hallucination_timer <= 0.0:
			_trigger_hallucination()
			hallucination_timer = hallucination_interval
	
	# Death at stage 4
	if current_stage >= 4:
		_kill_player()


func start(player_node: CharacterBody3D) -> void:
	player = player_node
	if player.has_method("get") and "base_speed" in player:
		player_base_speed = player.base_speed
	else:
		player_base_speed = 3.0
	is_active = true
	darkness_timer = 0.0
	current_stage = 0


func stop() -> void:
	is_active = false
	darkness_timer = 0.0
	current_stage = 0
	if darkness_material:
		darkness_material.set_shader_parameter("darkness_intensity", 0.0)
		darkness_material.set_shader_parameter("wobble_intensity", 0.0)


func reset_darkness() -> void:
	## Call this when the player uses a flash or enters a lit area
	darkness_timer = 0.0
	current_stage = 0
	_apply_stage_effects()
	_update_shader()


func _calculate_stage() -> int:
	if darkness_timer >= STAGE_4_TIME:
		return 4
	elif darkness_timer >= STAGE_3_TIME:
		return 3
	elif darkness_timer >= STAGE_2_TIME:
		return 2
	elif darkness_timer >= STAGE_1_TIME:
		return 1
	return 0


func _apply_stage_effects() -> void:
	if not player:
		return
	
	match current_stage:
		0:
			# Normal — restore speed
			if "base_speed" in player:
				player.base_speed = player_base_speed
		1:
			# Subtle vignette only — no gameplay effects
			pass
		2:
			# Speed reduction 20%
			if "base_speed" in player:
				player.base_speed = player_base_speed * 0.8
		3:
			# Near blackout, hallucinatins, alert monster
			if "base_speed" in player:
				player.base_speed = player_base_speed * 0.6
		4:
			# Death
			pass


func _update_shader() -> void:
	if not darkness_material:
		return
	
	var intensity: float = 0.0
	var wobble: float = 0.0
	
	match current_stage:
		0:
			intensity = clampf(darkness_timer / STAGE_1_TIME * 0.15, 0.0, 0.15)
		1:
			intensity = lerpf(0.15, 0.4, (darkness_timer - STAGE_1_TIME) / (STAGE_2_TIME - STAGE_1_TIME))
		2:
			intensity = lerpf(0.4, 0.7, (darkness_timer - STAGE_2_TIME) / (STAGE_3_TIME - STAGE_2_TIME))
			wobble = lerpf(0.0, 0.3, (darkness_timer - STAGE_2_TIME) / (STAGE_3_TIME - STAGE_2_TIME))
		3:
			intensity = lerpf(0.7, 0.95, (darkness_timer - STAGE_3_TIME) / (STAGE_4_TIME - STAGE_3_TIME))
			wobble = lerpf(0.3, 1.0, (darkness_timer - STAGE_3_TIME) / (STAGE_4_TIME - STAGE_3_TIME))
		4:
			intensity = 1.0
			wobble = 1.0
	
	darkness_material.set_shader_parameter("darkness_intensity", intensity)
	darkness_material.set_shader_parameter("wobble_intensity", wobble)


func _check_player_in_light() -> bool:
	if not player:
		return false
	
	# Check if the player's camera flash is currently firing
	var flash_node: Node = player.find_child("FlashLight", true, false)
	if flash_node and flash_node.has_method("is_charging"):
		if flash_node.light_energy > 1.0:
			return true
	
	# Check proximity to any OmniLight3D or SpotLight3D in the scene
	var lights: Array[Node] = get_tree().get_nodes_in_group("light_source")
	for light_node: Node in lights:
		if light_node is OmniLight3D:
			var omni := light_node as OmniLight3D
			if omni.light_energy > 0.1:
				var dist: float = player.global_position.distance_to(omni.global_position)
				if dist < omni.omni_range:
					return true
		elif light_node is SpotLight3D:
			var spot := light_node as SpotLight3D
			if spot.light_energy > 0.1:
				var dist: float = player.global_position.distance_to(spot.global_position)
				if dist < spot.spot_range:
					return true
	
	return false


func _trigger_hallucination() -> void:
	if not player:
		return
	
	var noise_system: Node = get_node_or_null("/root/NoiseSystem")
	if noise_system and noise_system.has_method("emit_noise"):
		var random_offset := Vector3(
			randf_range(-10.0, 10.0),
			0.0,
			randf_range(-10.0, 10.0)
		)
		noise_system.emit_noise(player.global_position + random_offset, 3.0, self)
	
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio and audio.has_method("play_sfx"):
		audio.play_sfx("heartbeat", player.global_position, randf_range(0.9, 1.3))


func _kill_player() -> void:
	is_active = false
	player_died_from_darkness.emit()
	# TODO: Trigger death screen / game over
	print("[DarknessSystem] Player died from prolonged darkness exposure!")


func _create_darkness_overlay() -> void:
	darkness_overlay = CanvasLayer.new()
	darkness_overlay.layer = 97
	darkness_overlay.name = "DarknessOverlay"
	
	var color_rect := ColorRect.new()
	color_rect.anchor_right = 1.0
	color_rect.anchor_bottom = 1.0
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var shader := load("res://shaders/darkness_vignette.gdshader") as Shader
	if shader:
		darkness_material = ShaderMaterial.new()
		darkness_material.shader = shader
		darkness_material.set_shader_parameter("darkness_intensity", 0.0)
		darkness_material.set_shader_parameter("wobble_intensity", 0.0)
		color_rect.material = darkness_material
	
	darkness_overlay.add_child(color_rect)
	add_child.call_deferred(darkness_overlay)
