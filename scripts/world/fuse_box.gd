## Fuse Box — Mission objective requiring a timed interaction
## Player must hold E for 5 seconds while generating continuous noise

extends Interactable

## Noise radius while repairing
@export var repair_noise_radius: float = 20.0

## Visual indicator
@onready var indicator_light: OmniLight3D = $IndicatorLight if has_node("IndicatorLight") else null

var noise_emit_timer: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group("mission_object")
	interaction_prompt = "Hold E - Repair Fuse Box (5s)"
	interaction_time = 5.0  # Must hold for 5 seconds
	one_shot = true
	
	interacted.connect(_on_repaired)
	interaction_started.connect(_on_repair_started)
	interaction_cancelled.connect(_on_repair_cancelled)


func _process(delta: float) -> void:
	super._process(delta)
	
	# Emit noise while being repaired
	if is_being_interacted:
		noise_emit_timer -= delta
		if noise_emit_timer <= 0.0:
			var noise_system: Node = get_node_or_null("/root/NoiseSystem")
			if noise_system and noise_system.has_method("emit_noise"):
				noise_system.emit_noise(global_position, repair_noise_radius, self)
			noise_emit_timer = 0.5  # Emit noise every 0.5s
		
		# Visual feedback: flickering during repair
		if indicator_light:
			indicator_light.light_energy = randf_range(0.2, 0.8)
			indicator_light.light_color = Color.YELLOW


func _on_repair_started(_player: Node3D) -> void:
	noise_emit_timer = 0.0
	print("[FuseBox] Repair started...")


func _on_repair_cancelled(_player: Node3D) -> void:
	if indicator_light:
		indicator_light.light_energy = 0.2
		indicator_light.light_color = Color.RED
	print("[FuseBox] Repair cancelled!")


func _on_repaired(_player: Node3D) -> void:
	if indicator_light:
		indicator_light.light_color = Color.GREEN
		indicator_light.light_energy = 1.5
	
	# Report to mission manager
	var mission_mgr: Node = get_node_or_null("/root/MissionManager")
	if mission_mgr and mission_mgr.has_method("report_objective_complete"):
		mission_mgr.report_objective_complete("fuse_boxes")
	
	print("[FuseBox] Fuse box repaired!")
