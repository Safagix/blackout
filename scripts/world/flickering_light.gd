## Flickering Light — Dim flickering light for retro horror atmosphere
extends OmniLight3D

@export var min_energy: float = 0.05
@export var max_energy: float = 0.4
@export var flicker_speed: float = 0.05
@export var flicker_chance: float = 0.4

var time_passed: float = 0.0
var target_energy: float = 0.2

func _ready() -> void:
	light_energy = target_energy

func _process(delta: float) -> void:
	time_passed += delta
	if time_passed >= flicker_speed:
		time_passed = 0.0
		if randf() < flicker_chance:
			# Flicker!
			target_energy = randf_range(min_energy, max_energy)
		else:
			# Rest at baseline
			target_energy = max_energy
	
	# Smoothly lerp towards target energy
	light_energy = lerp(light_energy, target_energy, delta * 20.0)
