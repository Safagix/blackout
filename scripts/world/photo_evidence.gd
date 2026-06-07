## Photo Evidence — Mission objective requiring a charged flash photo
## Player must use charged flash within range of the symbol

extends Interactable

## Maximum distance for the photo to count
@export var photo_range: float = 5.0

## Visual
@onready var indicator_light: OmniLight3D = $IndicatorLight if has_node("IndicatorLight") else null

var is_photographed: bool = false


func _ready() -> void:
	super._ready()
	add_to_group("mission_object")
	add_to_group("photo_evidence")
	interaction_prompt = "Use charged flash to photograph"
	interaction_time = 0.0
	one_shot = true
	
	# This object is NOT activated by pressing E
	# Instead, it listens for flash events
	# We need to find the player's flash and connect to it
	# This will be done when the player enters the game
	_connect_flash_signals.call_deferred()


func _connect_flash_signals() -> void:
	# Find all flash lights in the scene
	await get_tree().process_frame
	await get_tree().process_frame
	
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	for player: Node in players:
		var flash: Node = player.find_child("FlashLight", true, false)
		if flash and flash.has_signal("flash_fired"):
			flash.flash_fired.connect(_on_flash_nearby)


func _on_flash_nearby(flash_position: Vector3, is_charged: bool) -> void:
	if is_photographed or has_been_used:
		return
	
	if not is_charged:
		return  # Must be charged flash
	
	var dist: float = global_position.distance_to(flash_position)
	if dist > photo_range:
		return
	
	# Photo taken!
	is_photographed = true
	has_been_used = true
	
	if indicator_light:
		indicator_light.light_color = Color.CYAN
		indicator_light.light_energy = 2.0
	
	# Report to mission manager
	var mission_mgr: Node = get_node_or_null("/root/MissionManager")
	if mission_mgr and mission_mgr.has_method("report_objective_complete"):
		mission_mgr.report_objective_complete("photograph_evidence")
	
	print("[PhotoEvidence] Evidence photographed!")
