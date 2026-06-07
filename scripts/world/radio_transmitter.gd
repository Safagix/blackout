## Radio Transmitter — Mission objective that emits noise when activated
## Extends Interactable for E-press interaction

extends Interactable

## Duration the radio emits noise after activation (seconds)
@export var broadcast_duration: float = 10.0
## Noise radius while broadcasting
@export var broadcast_noise_radius: float = 25.0

var is_broadcasting: bool = false
var broadcast_timer: float = 0.0

## Visual indicator
@onready var indicator_light: OmniLight3D = $IndicatorLight if has_node("IndicatorLight") else null


func _ready() -> void:
	super._ready()
	add_to_group("mission_object")
	interaction_prompt = "Press E - Activate Radio"
	interaction_time = 0.0  # Instant activation
	one_shot = true
	
	# Connect our own interacted signal
	interacted.connect(_on_activated)


func _process(delta: float) -> void:
	super._process(delta)
	
	if is_broadcasting:
		broadcast_timer -= delta
		
		# Continuously emit noise while broadcasting
		var noise_system: Node = get_node_or_null("/root/NoiseSystem")
		if noise_system and noise_system.has_method("emit_noise"):
			noise_system.emit_noise(global_position, broadcast_noise_radius, self)
		
		# Visual: flickering light
		if indicator_light:
			indicator_light.light_energy = randf_range(0.5, 1.5)
		
		if broadcast_timer <= 0.0:
			is_broadcasting = false
			if indicator_light:
				indicator_light.light_energy = 0.0


func _on_activated(_player: Node3D) -> void:
	is_broadcasting = true
	broadcast_timer = broadcast_duration
	
	if indicator_light:
		indicator_light.light_color = Color.GREEN
		indicator_light.light_energy = 1.0
	
	# Report to mission manager
	var mission_mgr: Node = get_node_or_null("/root/MissionManager")
	if mission_mgr and mission_mgr.has_method("report_objective_complete"):
		mission_mgr.report_objective_complete("radio_signal")
	
	print("[Radio] Transmitter activated! Broadcasting for ", broadcast_duration, "s")
