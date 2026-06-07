## Interactable — Base class for all objects the player can interact with
## Uses Area3D for proximity detection + raycast check from player camera

class_name Interactable
extends Area3D

signal interacted(player: Node3D)
signal interaction_started(player: Node3D)
signal interaction_cancelled(player: Node3D)

## Text shown when player looks at this object
@export var interaction_prompt: String = "Press E"
## Time required to hold E to complete interaction (0 = instant)
@export var interaction_time: float = 0.0
## Whether the interaction can only happen once
@export var one_shot: bool = true
## Whether this interactable has been used
var has_been_used: bool = false

## Interaction progress tracking
var is_being_interacted: bool = false
var interaction_progress: float = 0.0
var interacting_player: Node3D = null

## Interaction range for raycast check
@export var interaction_range: float = 3.0

## Visual highlight when player looks at this
var is_highlighted: bool = false


func _ready() -> void:
	add_to_group("interactable")
	# Ensure monitoring is on
	monitoring = true
	monitorable = true


func _process(delta: float) -> void:
	if is_being_interacted and interacting_player:
		if interaction_time > 0.0:
			# Timed interaction
			if Input.is_action_pressed("interact"):
				interaction_progress += delta
				if interaction_progress >= interaction_time:
					_complete_interaction()
			else:
				# Player released the button — cancel
				_cancel_interaction()
		# Instant interactions are handled in try_interact()


func try_interact(player: Node3D) -> bool:
	## Called by the player when pressing E while looking at this object.
	## Returns true if interaction started/completed.
	
	if one_shot and has_been_used:
		return false
	
	if is_being_interacted:
		return false
	
	if interaction_time <= 0.0:
		# Instant interaction
		interacting_player = player
		_complete_interaction()
		return true
	else:
		# Start timed interaction
		is_being_interacted = true
		interaction_progress = 0.0
		interacting_player = player
		interaction_started.emit(player)
		return true


func _complete_interaction() -> void:
	is_being_interacted = false
	has_been_used = true
	interacted.emit(interacting_player)
	
	# Generate noise
	var noise_system: Node = get_node_or_null("/root/NoiseSystem")
	if noise_system and noise_system.has_method("emit_noise"):
		noise_system.emit_noise(global_position, 10.0, self)
	
	interacting_player = null
	interaction_progress = 0.0


func _cancel_interaction() -> void:
	is_being_interacted = false
	interaction_progress = 0.0
	interaction_cancelled.emit(interacting_player)
	interacting_player = null


func get_progress_ratio() -> float:
	if interaction_time <= 0.0:
		return 1.0 if has_been_used else 0.0
	return clampf(interaction_progress / interaction_time, 0.0, 1.0)
