## Noise System — Global singleton for sound propagation
## Any system can emit noise at a position; the monster listens for nearby sounds.
## Register as autoload: NoiseSystem

extends Node

signal noise_emitted(noise_position: Vector3, noise_radius: float, noise_source: Node)

## All active noise events (for debug visualization)
var active_noises: Array[Dictionary] = []

## How long a noise event persists in memory (seconds)
@export var noise_memory_duration: float = 5.0


func _process(_delta: float) -> void:
	# Clean up expired noise events
	var current_time: float = Time.get_ticks_msec() / 1000.0
	active_noises = active_noises.filter(
		func(n: Dictionary) -> bool:
			return current_time - n.timestamp < noise_memory_duration
	)


## Emit a noise event at a world position.
## radius: how far the sound carries (meters)
## source: the Node that generated the noise (for filtering self-noise)
func emit_noise(noise_position: Vector3, radius: float, source: Node = null) -> void:
	var noise_event: Dictionary = {
		"position": noise_position,
		"radius": radius,
		"source": source,
		"timestamp": Time.get_ticks_msec() / 1000.0,
	}
	active_noises.append(noise_event)
	noise_emitted.emit(noise_position, radius, source)


## Check if a listener at a given position can hear any recent noise.
## Returns the closest audible noise position, or Vector3.INF if none.
func get_nearest_audible_noise(listener_position: Vector3) -> Vector3:
	var nearest_pos: Vector3 = Vector3.INF
	var nearest_dist: float = INF
	
	for noise: Dictionary in active_noises:
		var dist: float = listener_position.distance_to(noise.position)
		if dist <= noise.radius and dist < nearest_dist:
			nearest_dist = dist
			nearest_pos = noise.position
	
	return nearest_pos


## Get all noises within hearing range of a position
func get_noises_in_range(listener_position: Vector3, hearing_range: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for noise: Dictionary in active_noises:
		var dist: float = listener_position.distance_to(noise.position)
		if dist <= minf(noise.radius, hearing_range):
			result.append(noise)
	return result
