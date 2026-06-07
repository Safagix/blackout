extends Node

signal player_connected(peer_id: int)
signal player_disconnected(peer_id: int)
signal connection_failed(reason: String)
signal lobby_ready()

enum NetworkRole { NONE, HOST, CLIENT }

var role: NetworkRole = NetworkRole.NONE
var peer: ENetMultiplayerPeer = null
var connected_peers: Array[int] = []
var default_port: int = 7777


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func host_game(port: int = 7777) -> Error:
	default_port = port
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, 4)
	if err != OK:
		connection_failed.emit("Failed to create server on port " + str(port))
		printerr("[NetworkManager] Failed to host on port ", port)
		return err

	multiplayer.multiplayer_peer = peer
	role = NetworkRole.HOST
	connected_peers.append(1)
	peer.peer_connected.connect(_on_peer_connected)
	peer.peer_disconnected.connect(_on_peer_disconnected)
	print("[NetworkManager] Hosting on port ", port, " - share your IP!")
	return OK


func join_game(ip: String, port: int = 7777) -> Error:
	default_port = port
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(ip, port)
	if err != OK:
		connection_failed.emit("Failed to connect to " + ip + ":" + str(port))
		printerr("[NetworkManager] Failed to join ", ip, ":", port)
		return err

	multiplayer.multiplayer_peer = peer
	role = NetworkRole.CLIENT
	peer.peer_connected.connect(_on_peer_connected)
	peer.peer_disconnected.connect(_on_peer_disconnected)
	print("[NetworkManager] Connecting to ", ip, ":", port)
	return OK


func leave_game() -> void:
	if peer:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = null
	role = NetworkRole.NONE
	connected_peers.clear()


func _on_peer_connected(id: int) -> void:
	connected_peers.append(id)
	player_connected.emit(id)
	print("[NetworkManager] Peer connected: ", id)


func _on_peer_disconnected(id: int) -> void:
	connected_peers.erase(id)
	player_disconnected.emit(id)
	print("[NetworkManager] Peer disconnected: ", id)


func get_local_ip() -> String:
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			return ip
	return "127.0.0.1"


func is_host() -> bool:
	return role == NetworkRole.HOST


func is_client() -> bool:
	return role == NetworkRole.CLIENT


func is_network_game() -> bool:
	return role != NetworkRole.NONE


func get_peer_count() -> int:
	return connected_peers.size()
