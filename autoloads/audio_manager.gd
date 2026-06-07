extends Node

const SFX_BASE := "res://Horror SFX Free"

var sfx_map: Dictionary = {
	"monster_idle": SFX_BASE + "/Monsters & Ghosts/Monster_breath.wav",
	"monster_alert": SFX_BASE + "/Monsters & Ghosts/Monster_grunt_long.wav",
	"monster_hunt": SFX_BASE + "/Monsters & Ghosts/Monster_Roar_4.wav",
	"monster_stun": SFX_BASE + "/Monsters & Ghosts/Injured.wav",
	"monster_hiss": SFX_BASE + "/Monsters & Ghosts/Hiss.wav",
	"monster_kill": SFX_BASE + "/Monsters & Ghosts/Bite.wav",
	"flash_quick": SFX_BASE + "/Stingers and Spooky Triggers/Metal_twang.wav",
	"flash_charged": SFX_BASE + "/Stingers and Spooky Triggers/Stinger.wav",
	"pickup_battery": SFX_BASE + "/Character/Swoosh_3.wav",
	"radio_static": SFX_BASE + "/Ambient/Radio_static.wav",
	"door_open": SFX_BASE + "/House & Office/Garage door.wav",
	"door_locked": SFX_BASE + "/House & Office/Door_handle_jiggle_checking if locked.wav",
	"fuse_spark": SFX_BASE + "/House & Office/switch.wav",
	"fuse_buzz": SFX_BASE + "/House & Office/Fluorescent light bulb buzz_2.wav",
	"game_over": SFX_BASE + "/Stingers and Spooky Triggers/Piano_stinger_dissonent.wav",
	"game_win": SFX_BASE + "/Stingers and Spooky Triggers/Piano_crescendo.wav",
	"jumpscare": SFX_BASE + "/Stingers and Spooky Triggers/Slow Stinger.wav",
	"ambient_spooky": SFX_BASE + "/Stingers and Spooky Triggers/Spooky Ambience.wav",
	"ambient_hunt": SFX_BASE + "/Stingers and Spooky Triggers/Suspenseful pitch increase.wav",
	"heartbeat": SFX_BASE + "/House & Office/Clock.wav",
	"death_scream": SFX_BASE + "/Ambient/Scream.wav",
}

var sound_cache: Dictionary = {}
var ambient_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var max_sfx_players: int = 8


func _ready() -> void:
	ambient_player = AudioStreamPlayer.new()
	ambient_player.bus = "Master"
	ambient_player.name = "AmbientPlayer"
	add_child(ambient_player)

	for i: int in range(max_sfx_players):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.name = "SFXPlayer" + str(i)
		add_child(p)
		sfx_players.append(p)


func _get_stream(sfx_name: String) -> AudioStream:
	if sfx_name in sound_cache:
		return sound_cache[sfx_name]

	var path: String = sfx_map.get(sfx_name, "")
	if path.is_empty():
		return null

	var stream: AudioStream = load(path) as AudioStream
	if stream:
		sound_cache[sfx_name] = stream
	return stream


func play_sfx(sfx_name: String, position_3d: Vector3 = Vector3.INF, pitch_scale: float = 1.0) -> void:
	var stream: AudioStream = _get_stream(sfx_name)
	if not stream:
		return

	if position_3d != Vector3.INF:
		_play_3d(stream, position_3d, pitch_scale)
	else:
		_play_2d(stream, pitch_scale)


func _play_2d(stream: AudioStream, pitch_scale: float) -> void:
	for p: AudioStreamPlayer in sfx_players:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = pitch_scale
			p.play()
			return
	var p := sfx_players[0]
	p.stream = stream
	p.pitch_scale = pitch_scale
	p.play()


func _play_3d(stream: AudioStream, position: Vector3, pitch_scale: float) -> void:
	var root := get_tree().current_scene
	if not root:
		return

	var existing: Node = root.find_child("_TempSfx3D_" + str(hash(position)), true, false)
	if existing:
		existing.queue_free()

	var p := AudioStreamPlayer3D.new()
	p.name = "_TempSfx3D_" + str(hash(position))
	p.stream = stream
	p.global_position = position
	p.pitch_scale = pitch_scale
	p.finished.connect(p.queue_free)
	p.autoplay = true
	root.add_child(p)


func play_ambient(ambient_name: String, volume_db: float = -10.0) -> void:
	stop_ambient()
	var stream: AudioStream = _get_stream(ambient_name)
	if not stream:
		return
	ambient_player.stream = stream
	ambient_player.volume_db = volume_db
	ambient_player.play()


func stop_ambient() -> void:
	if ambient_player.playing:
		ambient_player.stop()


func play_monster_sound(state: String, position_3d: Vector3) -> void:
	match state:
		"PATROL":
			if randf() < 0.01:
				play_sfx("monster_idle", position_3d, randf_range(0.8, 1.2))
		"ALERT":
			play_sfx("monster_alert", position_3d, randf_range(0.9, 1.1))
		"HUNT":
			play_sfx("monster_hunt", position_3d, randf_range(0.9, 1.1))
		"STUNNED":
			play_sfx("monster_stun", position_3d)
		"HUNGER":
			play_sfx("monster_hunt", position_3d, 1.3)
