extends Node
## Mreža: jedan igrač hosta (listen server), drugi se spaja preko IP-a
## (Tailscale IP, LAN IP ili 127.0.0.1 za test na istom računalu).

const PORT := 7777
const MAX_CLIENTS := 3

signal status_changed(text: String)

var last_error := ""
var restarting := false

func host() -> bool:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_CLIENTS)
	if err != OK:
		last_error = "Ne mogu otvoriti port %d (greška %d). Je li igra već pokrenuta?" % [PORT, err]
		status_changed.emit(last_error)
		return false
	multiplayer.multiplayer_peer = peer
	_connect_signals()
	get_tree().change_scene_to_file("res://scenes/world.tscn")
	return true

func join(ip: String) -> bool:
	ip = ip.strip_edges()
	if ip == "":
		ip = "127.0.0.1"
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, PORT)
	if err != OK:
		last_error = "Ne mogu se spojiti na %s (greška %d)." % [ip, err]
		status_changed.emit(last_error)
		return false
	multiplayer.multiplayer_peer = peer
	_connect_signals()
	status_changed.emit("Spajam se na %s ..." % ip)
	return true

func _connect_signals() -> void:
	if not multiplayer.connected_to_server.is_connected(_on_connected):
		multiplayer.connected_to_server.connect(_on_connected)
		multiplayer.connection_failed.connect(_on_failed)
		multiplayer.server_disconnected.connect(_on_server_gone)

func _on_connected() -> void:
	print("NET connected id=", multiplayer.get_unique_id())
	get_tree().change_scene_to_file("res://scenes/world.tscn")

func _on_failed() -> void:
	print("NET failed")
	leave("Spajanje nije uspjelo. Provjeri IP i da je host pokrenuo igru.")

func _on_server_gone() -> void:
	print("NET server gone")
	leave("Host je izašao iz igre.")

func leave(msg := "") -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	last_error = msg
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func local_ips() -> Array:
	var out := []
	for a in IP.get_local_addresses():
		if a.contains(":") or a.begins_with("127.") or a.begins_with("169.254"):
			continue
		out.append(a)
	return out
