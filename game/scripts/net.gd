extends Node
## Mreža. Tri načina:
##  1) ONLINE: spajanje na cloud server (WebSocket, wss://) — radi i u pregledniku i na Macu.
##  2) HOSTAJ: lokalni listen-server (ENet) — samo desktop, za LAN / Tailscale.
##  3) SERVER: dedicated server bez grafike (pokreće se na Renderu: --server).

const PORT := 7777
const MAX_PLAYERS := 4
## Adresa cloud servera. Može se pregaziti: ?server=wss://... (web) ili --url wss://... (desktop)
const DEFAULT_SERVER := "wss://zeljko-server.onrender.com"

signal status_changed(text: String)

var last_error := ""
var restarting := false
var dedicated := false
var server_url := DEFAULT_SERVER
var _retry_url := ""
var _retries := 0
var _signals_done := false

func _ready() -> void:
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('server') || ''")
		if typeof(q) == TYPE_STRING and q != "":
			server_url = q
	var args := OS.get_cmdline_user_args()
	var i := args.find("--url")
	if i >= 0 and i + 1 < args.size():
		server_url = args[i + 1]

# ---------- dedicated server ----------

func serve() -> void:
	dedicated = true
	var port := PORT
	if OS.get_environment("PORT") != "":
		port = OS.get_environment("PORT").to_int()
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_server(port)
	if err != OK:
		printerr("SERVER: ne mogu otvoriti port ", port, " err=", err)
		get_tree().quit(1)
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(func(id): printerr("SERVER: igrač ušao ", id, " (ukupno ", multiplayer.get_peers().size(), ")"))
	multiplayer.peer_disconnected.connect(func(id): printerr("SERVER: igrač izašao ", id, " (ostalo ", multiplayer.get_peers().size(), ")"))
	printerr("SERVER: sluša na portu ", port)
	# Render besplatni plan uspava server bez HTTP prometa — dok ima igrača, budi sam sebe.
	var ext := OS.get_environment("RENDER_EXTERNAL_URL")
	if ext != "":
		var t := Timer.new()
		t.wait_time = 240.0
		t.autostart = true
		t.timeout.connect(func():
			if not multiplayer.get_peers().is_empty():
				var r := HTTPRequest.new()
				add_child(r)
				r.request_completed.connect(func(_a, _b, _c, _d): r.queue_free())
				r.request(ext))
		add_child(t)
	get_tree().change_scene_to_file("res://scenes/world.tscn")

# ---------- lokalni host (ENet) ----------

func host() -> bool:
	if OS.has_feature("web"):
		return false
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_PLAYERS - 1)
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
	if ip.begins_with("ws://") or ip.begins_with("wss://"):
		return join_online(ip)
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, PORT)
	if err != OK:
		last_error = "Ne mogu se spojiti na %s (greška %d)." % [ip, err]
		status_changed.emit(last_error)
		return false
	multiplayer.multiplayer_peer = peer
	_connect_signals()
	_retry_url = ""
	status_changed.emit("Spajam se na %s ..." % ip)
	return true

# ---------- online (WebSocket) ----------

func join_online(url := "") -> bool:
	if url == "":
		url = server_url
	_retry_url = url
	_retries = 0
	_wake(url)
	return _try_ws()

func _wake(url: String) -> void:
	# Besplatni Render server "spava" — običan HTTP zahtjev ga budi.
	var http_url := url.replace("wss://", "https://").replace("ws://", "http://")
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(_a, _b, _c, _d): req.queue_free())
	req.timeout = 60
	req.request(http_url)

func _try_ws() -> bool:
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_client(_retry_url)
	if err != OK:
		last_error = "Ne mogu se spojiti (greška %d)." % err
		status_changed.emit(last_error)
		return false
	multiplayer.multiplayer_peer = peer
	_connect_signals()
	if _retries == 0:
		status_changed.emit("Spajam se na server ...")
	else:
		status_changed.emit("Budim server, pričekaj ... (%d)" % _retries)
	return true

func _connect_signals() -> void:
	if not _signals_done:
		_signals_done = true
		multiplayer.connected_to_server.connect(_on_connected)
		multiplayer.connection_failed.connect(_on_failed)
		multiplayer.server_disconnected.connect(_on_server_gone)

func _on_connected() -> void:
	print("NET connected id=", multiplayer.get_unique_id())
	status_changed.emit("Spojeno!")
	get_tree().change_scene_to_file("res://scenes/world.tscn")

func _on_failed() -> void:
	print("NET failed")
	if _retry_url != "" and _retries < 25:
		_retries += 1
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		get_tree().create_timer(4.0).timeout.connect(_try_ws)
		status_changed.emit("Budim server, pričekaj ... (%d)" % _retries)
		return
	leave("Spajanje nije uspjelo. Provjeri internet ili adresu servera.")

func _on_server_gone() -> void:
	print("NET server gone")
	leave("Veza sa serverom je prekinuta.")

func leave(msg := "") -> void:
	_retry_url = ""
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	last_error = msg
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func local_ips() -> Array:
	var out := []
	if OS.has_feature("web"):
		return out
	for a in IP.get_local_addresses():
		if a.contains(":") or a.begins_with("127.") or a.begins_with("169.254"):
			continue
		out.append(a)
	return out
