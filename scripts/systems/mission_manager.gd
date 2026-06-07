## Mission Manager — Selects and tracks 3 random missions per game session
## Register as autoload: MissionManager

extends Node

signal mission_started(mission_id: String)
signal mission_completed(mission_id: String)
signal mission_progress_updated(mission_id: String, current: int, total: int)
signal all_missions_complete()

## Definition of a single mission
class MissionData:
	var id: String
	var display_name: String
	var description: String
	var total_objectives: int
	var completed_objectives: int = 0
	var is_complete: bool = false

## Currently active missions
var active_missions: Array[MissionData] = []

## All available mission templates
var mission_pool: Array[Dictionary] = [
	{
		"id": "radio_signal",
		"name": "Señal de Emergencia",
		"description": "Activate 3 radio transmitters",
		"objectives": 3,
	},
	{
		"id": "photograph_evidence",
		"name": "Fotografía Evidencia",
		"description": "Photograph 3 marked symbols",
		"objectives": 3,
	},
	{
		"id": "fuse_boxes",
		"name": "Restaurar Fusibles",
		"description": "Restore power to 2 fuse boxes",
		"objectives": 2,
	},
]

## How many missions to select per game
@export var missions_per_game: int = 3

## Whether all missions are complete
var are_all_complete: bool = false


func _ready() -> void:
	pass


func start_new_game() -> void:
	## Call this when a new game session starts. Selects random missions.
	active_missions.clear()
	are_all_complete = false
	
	# Shuffle and pick missions
	var shuffled_pool: Array[Dictionary] = mission_pool.duplicate()
	shuffled_pool.shuffle()
	
	var count: int = mini(missions_per_game, shuffled_pool.size())
	for i: int in range(count):
		var template: Dictionary = shuffled_pool[i]
		var mission := MissionData.new()
		mission.id = template.id
		mission.display_name = template.name
		mission.description = template.description
		mission.total_objectives = template.objectives
		mission.completed_objectives = 0
		mission.is_complete = false
		active_missions.append(mission)
		mission_started.emit(mission.id)
	
	print("[MissionManager] Started game with missions: ", _get_mission_ids())


func _report_objective_complete_local(mission_id: String) -> void:
	## Called by mission objects (radio, fuse box, etc.) when an objective is done.
	for mission: MissionData in active_missions:
		if mission.id == mission_id and not mission.is_complete:
			mission.completed_objectives += 1
			mission_progress_updated.emit(
				mission.id,
				mission.completed_objectives,
				mission.total_objectives
			)
			
			if mission.completed_objectives >= mission.total_objectives:
				mission.is_complete = true
				mission_completed.emit(mission.id)
				print("[MissionManager] Mission complete: ", mission.display_name)
				_check_all_complete()
			return

@rpc("any_peer", "call_local", "reliable")
func _rpc_report_objective(mission_id: String) -> void:
	if not is_multiplayer_authority():
		_report_objective_complete_local(mission_id)


func get_mission_status() -> Array[Dictionary]:
	## Returns current status of all missions for HUD display
	var result: Array[Dictionary] = []
	for mission: MissionData in active_missions:
		result.append({
			"id": mission.id,
			"name": mission.display_name,
			"description": mission.description,
			"current": mission.completed_objectives,
			"total": mission.total_objectives,
			"complete": mission.is_complete,
		})
	return result


func is_mission_active(mission_id: String) -> bool:
	for mission: MissionData in active_missions:
		if mission.id == mission_id:
			return true
	return false


func _check_all_complete() -> void:
	for mission: MissionData in active_missions:
		if not mission.is_complete:
			return
	
	are_all_complete = true
	all_missions_complete.emit()
	print("[MissionManager] ALL MISSIONS COMPLETE! Escape is now possible!")


func _get_mission_ids() -> Array[String]:
	var ids: Array[String] = []
	for m: MissionData in active_missions:
		ids.append(m.id)
	return ids
