## Battery Pickup — Collectible that restores camera flash charges
## Place as an Area3D in the level. Glows faintly so players can find it.

extends Area3D

enum BatteryType {
	AA,      ## +3 charges
	NINE_V,  ## +8 charges (full recharge)
	BROKEN   ## +2 charges but causes shutter failures
}

@export var battery_type: BatteryType = BatteryType.AA

## Glow light for visibility in dark
@onready var glow_light: OmniLight3D = $GlowLight

## Visual bob animation
var bob_time: float = 0.0
var initial_y: float = 0.0


func _ready() -> void:
	add_to_group("pickup")
	body_entered.connect(_on_body_entered)
	initial_y = position.y
	
	# Set glow color based on type
	match battery_type:
		BatteryType.AA:
			if glow_light:
				glow_light.light_color = Color(0.8, 0.9, 1.0)
		BatteryType.NINE_V:
			if glow_light:
				glow_light.light_color = Color(0.2, 1.0, 0.3)
		BatteryType.BROKEN:
			if glow_light:
				glow_light.light_color = Color(1.0, 0.3, 0.1)


func _process(delta: float) -> void:
	# Gentle floating bob animation
	bob_time += delta * 2.0
	position.y = initial_y + sin(bob_time) * 0.1
	
	# Slow rotation
	rotation.y += delta * 1.5


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	
	# Find the camera flash component
	var flash_node: Node = body.find_child("FlashLight", true, false)
	if flash_node and flash_node.has_method("add_charges"):
		var charges: int = _get_charge_amount()
		flash_node.add_charges(charges)
		
		# TODO: Play pickup sound effect
		# TODO: If BROKEN type, trigger shutter failure mode on flash_node
		
		# Generate noise on pickup (small)
		var noise_system: Node = get_node_or_null("/root/NoiseSystem")
		if noise_system and noise_system.has_method("emit_noise"):
			noise_system.emit_noise(global_position, 5.0, self)
		
		# Self-destruct
		queue_free()


func _get_charge_amount() -> int:
	match battery_type:
		BatteryType.AA:
			return 3
		BatteryType.NINE_V:
			return 8
		BatteryType.BROKEN:
			return 2
	return 1
