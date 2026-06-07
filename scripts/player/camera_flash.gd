## Camera Flash System — The player's only weapon
## Attach this script to the SpotLight3D (FlashLight) node inside the FPC character.
## States: IDLE → CHARGING → READY → FIRING → COOLDOWN → IDLE

extends SpotLight3D

signal flash_fired(flash_position: Vector3, is_charged: bool)
signal charges_changed(current: int, maximum: int)

enum FlashState { IDLE, CHARGING, FIRING, COOLDOWN }

## Maximum number of flash charges the camera can hold
@export var max_charges: int = 8
## Cost of a quick flash (left click)
@export var quick_flash_cost: int = 1
## Cost of a charged flash (hold + release)
@export var charged_flash_cost: int = 2
## Time to fully charge the capacitor (seconds)
@export var charge_time: float = 2.0
## Cooldown between flashes (seconds)
@export var cooldown_time: float = 1.5
## Duration of the bright flash burst (seconds)
@export var flash_duration: float = 0.15
## Duration of charged flash burst (seconds)
@export var charged_flash_duration: float = 0.4
## Stun cone angle for monster detection (degrees)
@export var stun_cone_degrees: float = 60.0
## Quick flash light energy
@export var quick_flash_energy: float = 30.0
## Charged flash light energy
@export var charged_flash_energy: float = 80.0
## Minimum energy for the idle flashlight ambient glow
@export var ambient_energy: float = 0.0

var current_charges: int
var state: FlashState = FlashState.IDLE
var charge_progress: float = 0.0
var flash_timer: float = 0.0
var cooldown_timer: float = 0.0

# Reference to the flash overlay for screen white-out effect
var flash_overlay_material: ShaderMaterial = null
var flash_fade_timer: float = 0.0
var flash_fade_duration: float = 0.5

# Temporary OmniLight for area illumination during flash
var omni_flash: OmniLight3D = null


func _ready() -> void:
	current_charges = max_charges
	light_energy = ambient_energy
	
	# Find or create flash overlay
	_setup_flash_overlay()
	
	charges_changed.emit(current_charges, max_charges)


func _process(delta: float) -> void:
	match state:
		FlashState.IDLE:
			_process_idle()
		FlashState.CHARGING:
			_process_charging(delta)
		FlashState.FIRING:
			_process_firing(delta)
		FlashState.COOLDOWN:
			_process_cooldown(delta)
	
	# Fade out flash overlay
	if flash_fade_timer > 0.0:
		flash_fade_timer -= delta
		var intensity: float = clamp(flash_fade_timer / flash_fade_duration, 0.0, 1.0)
		if flash_overlay_material:
			flash_overlay_material.set_shader_parameter("flash_intensity", intensity)
	
	# Fade out omni flash
	if omni_flash and omni_flash.light_energy > 0.0:
		omni_flash.light_energy = lerp(omni_flash.light_energy, 0.0, delta * 8.0)
		if omni_flash.light_energy < 0.01:
			omni_flash.light_energy = 0.0


func _process_idle() -> void:
	if current_charges <= 0:
		return
	
	if Input.is_action_just_pressed("goat_interact"):
		# Start charging
		state = FlashState.CHARGING
		charge_progress = 0.0


func _process_charging(delta: float) -> void:
	if Input.is_action_pressed("goat_interact"):
		charge_progress += delta
		
		# Visual feedback: ramp up light energy while charging
		var charge_ratio: float = clamp(charge_progress / charge_time, 0.0, 1.0)
		light_energy = lerp(ambient_energy, 2.0, charge_ratio)
		
		# Audio feedback could go here (ascending pitch)
	else:
		# Button released — fire!
		if charge_progress >= charge_time:
			# Fully charged flash
			_fire_flash(true)
		else:
			# Quick flash (not enough charge time)
			_fire_flash(false)


func _process_firing(delta: float) -> void:
	flash_timer -= delta
	if flash_timer <= 0.0:
		light_energy = ambient_energy
		state = FlashState.COOLDOWN
		cooldown_timer = cooldown_time


func _process_cooldown(delta: float) -> void:
	cooldown_timer -= delta
	if cooldown_timer <= 0.0:
		state = FlashState.IDLE


func _fire_flash(is_charged: bool) -> void:
	var cost: int = charged_flash_cost if is_charged else quick_flash_cost
	
	if current_charges < cost:
		# Not enough charges — quick flash with whatever we have
		if current_charges > 0:
			cost = current_charges
			is_charged = false
		else:
			state = FlashState.IDLE
			light_energy = ambient_energy
			return
	
	# Consume charges
	current_charges -= cost
	charges_changed.emit(current_charges, max_charges)
	
	# Set flash light properties
	if is_charged:
		light_energy = charged_flash_energy
		flash_timer = charged_flash_duration
		spot_angle = stun_cone_degrees
	else:
		light_energy = quick_flash_energy
		flash_timer = flash_duration
		spot_angle = 45.0
	
	state = FlashState.FIRING
	
	# Screen white-out effect
	flash_fade_timer = flash_fade_duration
	if flash_overlay_material:
		flash_overlay_material.set_shader_parameter("flash_intensity", 1.0 if is_charged else 0.6)
	
	# Area illumination burst via OmniLight
	if omni_flash:
		omni_flash.light_energy = 20.0 if is_charged else 8.0
	
	flash_fired.emit(global_position, is_charged)
	_rpc_flash_fired.rpc(global_position, is_charged)


@rpc("any_peer", "call_local", "reliable")
func _rpc_flash_fired(pos: Vector3, charged: bool) -> void:
	if not is_multiplayer_authority():
		flash_fired.emit(pos, charged)
		var audio: Node = get_node_or_null("/root/AudioManager")
		if audio and audio.has_method("play_sfx"):
			audio.play_sfx("flash_charged" if charged else "flash_quick", pos)


func add_charges(amount: int) -> void:
	current_charges = clampi(current_charges + amount, 0, max_charges)
	charges_changed.emit(current_charges, max_charges)


func get_charge_ratio() -> float:
	return float(current_charges) / float(max_charges) if max_charges > 0 else 0.0


func is_charging() -> bool:
	return state == FlashState.CHARGING


func _setup_flash_overlay() -> void:
	# Create the flash overlay CanvasLayer + ColorRect at runtime
	var canvas_layer := CanvasLayer.new()
	canvas_layer.layer = 98
	canvas_layer.name = "FlashOverlay"
	
	var color_rect := ColorRect.new()
	color_rect.anchor_right = 1.0
	color_rect.anchor_bottom = 1.0
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Load flash shader
	var shader := load("res://shaders/flash_effect.gdshader") as Shader
	if shader:
		flash_overlay_material = ShaderMaterial.new()
		flash_overlay_material.shader = shader
		flash_overlay_material.set_shader_parameter("flash_intensity", 0.0)
		color_rect.material = flash_overlay_material
	
	canvas_layer.add_child(color_rect)
	
	# Add to the character root (go up from SpotLight → Camera → Head → Character)
	var character_root := get_parent().get_parent().get_parent()
	if character_root:
		character_root.add_child.call_deferred(canvas_layer)
	
	# Create OmniLight for area illumination
	omni_flash = OmniLight3D.new()
	omni_flash.name = "FlashOmni"
	omni_flash.light_energy = 0.0
	omni_flash.omni_range = 15.0
	omni_flash.shadow_enabled = false
	add_child(omni_flash)
