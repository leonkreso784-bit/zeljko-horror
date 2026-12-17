extends Node3D
## Svijet: generira mapu (deterministički, isto na oba računala), vodi priču, ciljeve,
## interakcije, jumpscareove i HUD. Server je autoritet za stanje igre.

const PH := "res://assets/polyhaven/models/%s/%s.gltf"
const TEX := "res://assets/polyhaven/textures/%s_%s.jpg"
const HOUSE_MIN := Vector2(-10, -50)
const HOUSE_MAX := Vector2(10, -30)
const SPAWN := Vector3(1.5, 0, 91)
const PATH_PTS := [Vector2(0, 97), Vector2(3, 82), Vector2(-5, 66), Vector2(-9, 50), Vector2(1, 32), Vector2(7, 16), Vector2(1, 0), Vector2(0, -14), Vector2(0, -29)]

var act := 0                  # 0 šuma, 1 imanje, 2 kuća, 3 bijeg, 4 kraj
var keys := {}                # "house": true, "basement": true
var inter := {}               # iid -> {node, type, ...}
var doors := []               # iid-ovi vrata
var noises := []
var house_lights: Array[Light3D] = []
var blackout := false
var game_ended := false
var players_root: Node3D
var net_t := 0.0
var zeljko: CharacterBody3D
var damir: CharacterBody3D
var nav: NavigationRegion3D
var rng := RandomNumberGenerator.new()
var mats := {}
var house_entered := false
var ready_peers: Array[int] = []

# HUD
var hud: CanvasLayer
var prompt_lbl: Label
var prog: ProgressBar
var obj_lbl: Label
var note_panel: PanelContainer
var note_lbl: Label
var bat_bar: ProgressBar
var sta_bar: ProgressBar
var rec_lbl: Label
var red: ColorRect
var down_lbl: Label
var scare_rect: TextureRect
var scare_t := 0.0
var big_lbl: Label
var menu: VBoxContainer
var fade: ColorRect
var vhs_mat: ShaderMaterial
var last_obj := ""
var obj_flash := 0.0
var time_t := 0.0

# jumpscare stanje (lokalno)
var scares_done := {}
var phantom: Humanoid = null
var phantom_mode := ""
var phantom_t := 0.0
var phantom_vel := Vector3.ZERO
var random_ev_t := 45.0
var chase_music: AudioStreamPlayer
var heart: AudioStreamPlayer
var chased_local := false

func _ready() -> void:
	rng.seed = 1337
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map, 0.3)
	NavigationServer3D.map_set_cell_height(get_world_3d().navigation_map, 0.2)
	_environment()
	nav = NavigationRegion3D.new()
	add_child(nav)
	_ground()
	_road_and_van()
	_forest()
	_house()
	_estate()
	_story_items()
	_build_hud()
	_audio()

	damir = CharacterBody3D.new()
	damir.name = "Damir"
	damir.set_script(load("res://scripts/damir.gd"))
	add_child(damir)
	damir.position = Vector3(-7.5, -3.5, -34.5)
	damir.rotation.y = PI / 2
	_make_inter("damir", damir, "damir", Vector3(0.8, 1.4, 0.8), Vector3(0, 0.7, 0))

	zeljko = CharacterBody3D.new()
	zeljko.name = "Zeljko"
	zeljko.set_script(load("res://scripts/zeljko.gd"))
	add_child(zeljko)
	zeljko.position = Vector3(2, 0, -26)

	players_root = Node3D.new()
	players_root.name = "Players"
	add_child(players_root)

	_bake_nav()

	if multiplayer.is_server():
		multiplayer.peer_disconnected.connect(_on_peer_left)
		Net.restarting = false
		if not Net.dedicated:
			_add_player(1)
	else:
		client_ready.rpc_id(1)
	_intro()
	print("WORLD READY server=", multiplayer.is_server(), " t=", Time.get_ticks_msec())
	if "--shot" in OS.get_cmdline_user_args():
		_shot_tour()
	if "--gametest" in OS.get_cmdline_user_args():
		_game_test()
	if "--mptest" in OS.get_cmdline_user_args():
		await get_tree().create_timer(25.0 if multiplayer.is_server() else 10.0).timeout
		var names := []
		for p in players_root.get_children():
			names.append("%s@%s" % [p.name, p.global_position.snapped(Vector3.ONE * 0.1)])
		print("MPTEST me=%d server=%s players=%s zeljko=%s damir=%s nav_polys=%d" % [multiplayer.get_unique_id(), multiplayer.is_server(), names, zeljko.global_position.snapped(Vector3.ONE * 0.1), damir.global_position.snapped(Vector3.ONE * 0.1), nav.navigation_mesh.get_polygon_count()])
		get_tree().quit()

func _game_test() -> void:
	await get_tree().create_timer(3.0).timeout
	var p: Node3D = local_player()
	print("T act=", act, " nav=", nav.navigation_mesh.get_polygon_count())
	p.global_position = Vector3(0, 0.3, -10)
	await get_tree().create_timer(1.0).timeout
	print("T act after clearing=", act, " zeljko_state=", zeljko.state)
	request_interact("key_house")
	await get_tree().create_timer(0.3).timeout
	print("T keys=", keys)
	request_interact("door_front")
	await get_tree().create_timer(0.5).timeout
	print("T front locked=", inter["door_front"]["locked"], " open=", inter["door_front"]["open"], " act=", act)
	# potjera: stavi igrača ispred Željka
	zeljko.global_position = Vector3(0, 0, -36)
	zeljko.rotation.y = 0.0
	p.global_position = Vector3(0, 0.3, -31.5)
	var caught := false
	for i in 80:
		await get_tree().create_timer(0.1).timeout
		if p.downed:
			caught = true
			break
	print("T zeljko_state=", zeljko.state, " caught=", caught, " zpos=", zeljko.global_position.snapped(Vector3.ONE * 0.1))
	p.set_downed(false)
	request_interact("key_basement")
	request_interact("door_cell")
	await get_tree().create_timer(0.5).timeout
	print("T cell locked=", inter["door_cell"]["locked"], " keys=", keys)
	request_interact("damir")
	await get_tree().create_timer(0.5).timeout
	print("T damir_state=", damir.state, " act=", act, " blackout=", blackout)
	p.global_position = Vector3(-4, -3.2, -34)
	await get_tree().create_timer(3.0).timeout
	print("T damir follows dist=", damir.global_position.distance_to(p.global_position))
	await get_tree().create_timer(1.0).timeout
	print("T zeljko after ambush=", zeljko.global_position.snapped(Vector3.ONE * 0.1), " state=", zeljko.state)
	p.global_position = Vector3(0, 0.3, 90)
	damir.global_position = Vector3(0, 0.2, 89)
	await get_tree().create_timer(1.0).timeout
	print("T game_ended=", game_ended, " act=", act)
	get_tree().quit()

func _shot_tour() -> void:
	var out := OS.get_environment("SHOT_DIR")
	var cam := Camera3D.new()
	cam.fov = 75
	add_child(cam)
	await get_tree().create_timer(3.0).timeout
	fade.visible = false; big_lbl.visible = false
	var spots := [
		["01_start", Vector3(1.5, 1.6, 91), Vector3(0, 1.4, 80)],
		["02_forest", Vector3(-6, 1.6, 60), Vector3(-9, 1.4, 48)],
		["03_house", Vector3(3, 1.7, -8), Vector3(0, 3, -35)],
		["04_front", Vector3(1, 1.6, -22), Vector3(0, 2, -32)],
		["05_living", Vector3(-3.6, 1.6, -31), Vector3(-9, 0.8, -38)],
		["06_hall", Vector3(0, 1.6, -31), Vector3(0, 1.8, -45)],
		["07_upstairs", Vector3(-3.6, 5.0, -31), Vector3(-9, 3.9, -38)],
		["08_basement", Vector3(-3.8, -1.9, -34), Vector3(-7.5, -2.6, -34.5)],
		["09_zeljko", zeljko.global_position + Vector3(0.5, 1.7, 2.2), zeljko.global_position + Vector3(0, 1.7, 0)],
		["10_kidroom", Vector3(-3.6, 5.0, -48), Vector3(-8, 3.6, -44)],
	]
	for s in spots:
		cam.global_position = s[1]
		cam.look_at(s[2], Vector3.UP)
		cam.current = true
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/" + s[0] + ".png")
	get_tree().quit()

# ======================= MREŽA =======================
# Vlastiti, jednostavan sustav: server šalje stanje SAMO igračima koji su javili da je
# njihov svijet učitan (ready_peers). Radi isto preko ENeta i WebSocketa.

## Pozovi metodu lokalno (na serveru) i na svim spremnim klijentima.
func _bcast(m: String, args := []) -> void:
	callv(m, args)
	for pid in ready_peers:
		callv("rpc_id", [pid, m] + args)

@rpc("any_peer", "reliable")
func client_ready() -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if players_root.get_child_count() >= Net.MAX_PLAYERS:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	sync_state.rpc_id(id, _state_dict())
	var existing := []
	for p in players_root.get_children():
		existing.append(p.name.to_int())
	if not existing.is_empty():
		add_players.rpc_id(id, existing)
	for pid in ready_peers:
		add_players.rpc_id(pid, [id])
	if not id in ready_peers:
		ready_peers.append(id)
	_add_player(id)
	add_players.rpc_id(id, [id])

@rpc("authority", "reliable")
func add_players(ids: Array) -> void:
	for id in ids:
		_add_player(id)

func _add_player(id: int) -> void:
	if players_root.has_node(str(id)):
		return
	var p: CharacterBody3D = load("res://scenes/player.tscn").instantiate()
	p.name = str(id)
	p.position = SPAWN + Vector3(1.4 * (id % 4), 0.3, 0)
	players_root.add_child(p)

@rpc("authority", "reliable")
func remove_player(id: int) -> void:
	var p := players_root.get_node_or_null(str(id))
	if p:
		p.queue_free()

func _on_peer_left(id: int) -> void:
	ready_peers.erase(id)
	_bcast("remove_player", [id])
	# dedicated server: kad svi izađu, nova igra za sljedeću ekipu
	if Net.dedicated:
		get_tree().create_timer(2.0).timeout.connect(func():
			if multiplayer.get_peers().is_empty():
				printerr("SERVER: svi izašli — resetiram svijet")
				get_tree().reload_current_scene())

## Klijent -> server: stanje vlastitog igrača.
@rpc("any_peer", "unreliable_ordered")
func pstate(pos: Vector3, yaw: float, pitch: float, light: bool, speed: float, sprint: bool, crouch: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if id == 0:
		id = 1
	_apply_pstate(id, pos, yaw, pitch, light, speed, sprint, crouch)
	if multiplayer.is_server():
		for pid in ready_peers:
			if pid != id:
				pstate_out.rpc_id(pid, id, pos, yaw, pitch, light, speed, sprint, crouch)

## Server -> klijenti: stanje drugih igrača.
@rpc("authority", "unreliable_ordered")
func pstate_out(id: int, pos: Vector3, yaw: float, pitch: float, light: bool, speed: float, sprint: bool, crouch: bool) -> void:
	_apply_pstate(id, pos, yaw, pitch, light, speed, sprint, crouch)

func _apply_pstate(id: int, pos: Vector3, yaw: float, pitch: float, light: bool, speed: float, sprint: bool, crouch: bool) -> void:
	var p := players_root.get_node_or_null(str(id))
	if p == null or p.is_local():
		return
	p.net_pos = pos
	p.net_yaw = yaw
	p.pitch = pitch
	p.light_on = light
	p.move_speed = speed
	p.sprinting = sprint
	p.crouching = crouch
	if not p.has_net:
		p.has_net = true
		p.global_position = pos

## Server -> klijenti: Željko i Damir.
@rpc("authority", "unreliable_ordered")
func npc_state(zp: Vector3, zr: float, zs: int, zsp: float, dp: Vector3, dr: float, ds: int, dsp: float) -> void:
	zeljko.net_pos = zp; zeljko.net_yaw = zr; zeljko.state = zs; zeljko.move_speed = zsp
	damir.net_pos = dp; damir.net_yaw = dr; damir.state = ds; damir.move_speed = dsp

@rpc("any_peer", "call_local", "reliable")
func player_downed(id: int, v: bool) -> void:
	var s := multiplayer.get_remote_sender_id()
	if s != 0 and s != 1:
		return
	var p := players_root.get_node_or_null(str(id))
	if p:
		p.set_downed(v)

func _net_tick(delta: float) -> void:
	net_t += delta
	if net_t < 0.066:
		return
	net_t = 0.0
	var lp := local_player()
	if lp:
		var args := [lp.global_position, lp.rotation.y, lp.pitch, lp.light_on, lp.move_speed, lp.sprinting, lp.crouching]
		if multiplayer.is_server():
			for pid in ready_peers:
				callv("rpc_id", [pid, "pstate_out", lp.name.to_int()] + args)
		elif multiplayer.multiplayer_peer and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			callv("rpc_id", [1, "pstate"] + args)
	if multiplayer.is_server():
		for pid in ready_peers:
			npc_state.rpc_id(pid, zeljko.global_position, zeljko.rotation.y, zeljko.state, zeljko.move_speed, damir.global_position, damir.rotation.y, damir.state, damir.move_speed)

func _state_dict() -> Dictionary:
	var d := {"act": act, "keys": keys, "blackout": blackout, "inter": {}}
	for iid in inter:
		var e: Dictionary = inter[iid]
		d["inter"][iid] = {"open": e.get("open", false), "locked": e.get("locked", false), "taken": e.get("taken", false)}
	return d

@rpc("authority", "reliable")
func sync_state(d: Dictionary) -> void:
	act = d["act"]
	keys = d["keys"]
	for iid in d["inter"]:
		if not inter.has(iid):
			continue
		var s: Dictionary = d["inter"][iid]
		var e: Dictionary = inter[iid]
		e["locked"] = s["locked"]
		if s["taken"]:
			_take_visual(iid)
		if e["type"] == "door" and s["open"] != e["open"]:
			_set_door(iid, s["open"], false)
	if d["blackout"]:
		_set_blackout(true)

# ======================= OKOLIŠ =======================

## Lagana grafika: preglednik i slabija računala (ili argument --low).
func low_gfx() -> bool:
	return OS.has_feature("web") or "--low" in OS.get_cmdline_user_args()

func _environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.01, 0.012, 0.025)
	sm.sky_horizon_color = Color(0.04, 0.045, 0.06)
	sm.ground_bottom_color = Color(0, 0, 0)
	sm.ground_horizon_color = Color(0.03, 0.03, 0.04)
	sm.sun_angle_max = 2.0
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.13, 0.15, 0.22)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.35
	env.ssao_enabled = true
	env.ssao_intensity = 2.5
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.06, 0.08)
	env.fog_density = 0.016
	env.fog_sky_affect = 0.9
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.014
	env.volumetric_fog_albedo = Color(0.6, 0.65, 0.75)
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_ambient_inject = 0.25
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 0.72
	if low_gfx():
		env.volumetric_fog_enabled = false
		env.ssao_enabled = false
		env.glow_enabled = false
		env.fog_density = 0.035
		get_viewport().scaling_3d_scale = 0.75
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.62, 0.85)
	moon.light_energy = 0.75
	moon.shadow_enabled = not low_gfx()
	moon.directional_shadow_max_distance = 60
	moon.light_volumetric_fog_energy = 0.6
	moon.rotation_degrees = Vector3(-38, 30, 0)
	add_child(moon)

func _mat(tex: String, scale := 0.35, tint := Color.WHITE) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [tex, scale, tint]
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	var dp := TEX % [tex, "Diffuse"]
	if ResourceLoader.exists(dp):
		m.albedo_texture = load(dp)
		var np := TEX % [tex, "nor_gl"]
		if ResourceLoader.exists(np):
			m.normal_enabled = true
			m.normal_texture = load(np)
	m.albedo_color = tint
	m.roughness = 0.92
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats[key] = m
	return m

func _box(pos: Vector3, size: Vector3, m: Material, collide := true, parent: Node = null) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm
	mi.material_override = m
	sb.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new(); sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		sb.add_to_group("nav")
	else:
		sb.collision_layer = 0
	(parent if parent else nav).add_child(sb)
	return sb

## Zid od a do b (u XZ), s otvorima [{c: udaljenost od a, w: širina, b: dno, t: vrh}]
func _wall(a: Vector2, b: Vector2, y0: float, h: float, m: Material, openings := [], thick := 0.25) -> void:
	var dir := (b - a)
	var length := dir.length()
	dir = dir.normalized()
	var cuts := []
	for o in openings:
		cuts.append(o)
	cuts.sort_custom(func(x, y): return x["c"] < y["c"])
	var segs := []   # [start, end, bottom, top]
	var cur := 0.0
	for o in cuts:
		var s: float = o["c"] - o["w"] / 2.0
		var e: float = o["c"] + o["w"] / 2.0
		if s > cur:
			segs.append([cur, s, 0.0, h])
		if o["b"] > 0.0:
			segs.append([s, e, 0.0, o["b"]])
		if o["t"] < h:
			segs.append([s, e, o["t"], h])
		cur = e
	if cur < length:
		segs.append([cur, length, 0.0, h])
	var yaw := atan2(dir.x, dir.y)
	for sg in segs:
		var mid: float = (sg[0] + sg[1]) / 2.0
		var w: float = sg[1] - sg[0]
		var hh: float = sg[3] - sg[2]
		if w < 0.01 or hh < 0.01:
			continue
		var c := a + dir * mid
		var sb := _box(Vector3(c.x, y0 + sg[2] + hh / 2.0, c.y), Vector3(thick, hh, w), m)
		sb.rotation.y = yaw

func _ramp(from: Vector3, to: Vector3, width: float, m: Material) -> void:
	var d := to - from
	var horiz := Vector2(d.x, d.z).length()
	var length := d.length()
	var sb := _box((from + to) / 2.0 - Vector3(0, 0.1, 0), Vector3(width, 0.2, length), m)
	sb.rotation.y = atan2(d.x, d.z)
	sb.rotate_object_local(Vector3.RIGHT, -atan2(d.y, horiz))
	# vizualne stube
	var steps := int(length / 0.3)
	for i in steps:
		var t := (i + 0.5) / steps
		var p := from.lerp(to, t)
		var st := _box(p + Vector3(0, 0.02, 0), Vector3(width, 0.08, 0.28), _mat("stair_planks", 0.6), false)
		st.rotation.y = atan2(d.x, d.z)

func _prop(name: String, pos: Vector3, yaw_deg := 0.0, scale := 1.0, collide := false, parent: Node = null) -> Node3D:
	var path := PH % [name, name]
	if ResourceLoader.exists("res://assets/trees/%s.glb" % name):
		path = "res://assets/trees/%s.glb" % name
	var n: Node3D
	if ResourceLoader.exists(path):
		n = load(path).instantiate()
	else:
		n = Node3D.new()
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.6, 0.8, 0.6)
		mi.mesh = bm; mi.position.y = 0.4
		mi.material_override = Humanoid.mat(Color(0.2, 0.15, 0.1))
		n.add_child(mi)
	n.position = pos
	n.rotation_degrees.y = yaw_deg
	n.scale = Vector3.ONE * scale
	(parent if parent else self).add_child(n)
	if collide:
		var bb := _aabb(n)
		if bb.size.length() > 0.05:
			var sb := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new(); sh.size = bb.size
			cs.shape = sh
			cs.position = bb.get_center()
			sb.add_child(cs)
			sb.add_to_group("nav")
			n.add_child(sb)
	return n

func _aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var inv := root.global_transform.affine_inverse()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var bb: AABB = (inv * m.global_transform) * m.get_aabb()
		if first:
			out = bb; first = false
		else:
			out = out.merge(bb)
	return out

func _vis_range(n: Node, dist: float) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as GeometryInstance3D).visibility_range_end = dist
		(mi as GeometryInstance3D).visibility_range_end_margin = 8.0
		(mi as GeometryInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF

# ======================= TEREN, CESTA, ŠUMA =======================

func _ground() -> void:
	var g := _mat("forest_leaves_02", 0.25)
	var y := -0.25
	var B := 115.0
	_box(Vector3(0, y, (HOUSE_MAX.y + B) / 2.0), Vector3(2 * B, 0.5, B - HOUSE_MAX.y), g)            # jug
	_box(Vector3(0, y, (HOUSE_MIN.y - B) / 2.0), Vector3(2 * B, 0.5, B + HOUSE_MIN.y), g)            # sjever
	_box(Vector3((HOUSE_MIN.x - B) / 2.0, y, -40), Vector3(B + HOUSE_MIN.x, 0.5, 20), g)            # zapad
	_box(Vector3((HOUSE_MAX.x + B) / 2.0, y, -40), Vector3(B - HOUSE_MAX.x, 0.5, 20), g)            # istok
	# rubovi svijeta
	var inv := StandardMaterial3D.new()
	for s in [Vector4(0, 108, 230, 1), Vector4(0, -108, 230, 1), Vector4(108, 0, 1, 230), Vector4(-108, 0, 1, 230)]:
		var w := _box(Vector3(s.x, 5, s.y), Vector3(s.z, 10, s.w), inv)
		w.get_child(0).visible = false
	# staza
	var mud := _mat("mud_forest", 0.3)
	for i in PATH_PTS.size() - 1:
		var a: Vector2 = PATH_PTS[i]
		var b: Vector2 = PATH_PTS[i + 1]
		var d := b - a
		var sb := _box(Vector3((a.x + b.x) / 2, 0.005, (a.y + b.y) / 2), Vector3(2.6, 0.02, d.length() + 2.6), mud, false)
		sb.rotation.y = atan2(d.x, d.y)

func _dist_to_path(p: Vector2) -> float:
	var best := INF
	for i in PATH_PTS.size() - 1:
		var a: Vector2 = PATH_PTS[i]
		var b: Vector2 = PATH_PTS[i + 1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_to(a + (b - a) * t))
	return best

func _road_and_van() -> void:
	var asphalt := _mat("asphalt_floor", 0.3, Color(0.35, 0.35, 0.35))
	if not ResourceLoader.exists(TEX % ["asphalt_floor", "Diffuse"]):
		asphalt = Humanoid.mat(Color(0.07, 0.07, 0.075), 0.95)
	_box(Vector3(0, 0.01, 101), Vector3(230, 0.04, 8), asphalt, false)
	# stari bijeli kombi, pokvaren, jedno svjetlo treperi
	var van := Node3D.new()
	van.position = Vector3(-3.5, 0, 100)
	van.rotation.y = PI / 2
	add_child(van)
	var white := Humanoid.mat(Color(0.62, 0.62, 0.58), 0.6)
	var dark := Humanoid.mat(Color(0.03, 0.03, 0.04), 0.2)
	_box(Vector3(0, 1.25, 0), Vector3(1.9, 1.6, 4.6), white, true, van)
	_box(Vector3(0, 1.6, 2.33), Vector3(1.7, 0.6, 0.05), dark, false, van)
	for x in [-0.95, 0.95]:
		for z in [-1.5, 1.5]:
			var w := MeshInstance3D.new()
			var cm := CylinderMesh.new(); cm.top_radius = 0.36; cm.bottom_radius = 0.36; cm.height = 0.25
			w.mesh = cm; w.material_override = dark
			w.rotation.z = PI / 2
			w.position = Vector3(x, 0.36, z)
			van.add_child(w)
	var hl := SpotLight3D.new()
	hl.light_color = Color(1, 0.9, 0.7)
	hl.light_energy = 4
	hl.spot_range = 25
	hl.spot_angle = 35
	hl.shadow_enabled = true
	hl.light_volumetric_fog_energy = 2.0
	hl.position = Vector3(0.6, 0.9, 2.35)
	hl.name = "Headlight"
	van.add_child(hl)
	hl.look_at(van.to_global(Vector3(0.6, 0.2, 12)) , Vector3.UP)

func _forest() -> void:
	var trees := ["fir_tree_01", "pine_tree_01", "fir_tree_01", "pine_tree_01", "dead_tree_trunk_02", "tree_small_02"]
	var under := ["fern_02", "fern_02", "rock_moss_set_01", "rock_moss_set_02", "pine_roots", "dry_branches_medium_01", "root_cluster_01", "tree_stump_01", "tree_stump_02", "boulder_01", "fir_sapling", "pine_sapling_medium", "dead_tree_trunk"]
	var placed: Array[Vector2] = []
	var tree_root := Node3D.new(); tree_root.name = "Trees"; nav.add_child(tree_root)
	var tries := 0
	var max_trees := 420
	while placed.size() < max_trees and tries < 9000:
		tries += 1
		var p := Vector2(rng.randf_range(-104, 104), rng.randf_range(-104, 95))
		if _dist_to_path(p) < 4.0:
			continue
		if p.distance_to(Vector2(0, -40)) < 26.0:
			continue
		if p.y > 92:
			continue
		var ok := true
		for q in placed:
			if p.distance_squared_to(q) < 25.0:
				ok = false; break
		if not ok:
			continue
		placed.append(p)
		var name: String = trees[rng.randi() % trees.size()]
		var sc := rng.randf_range(0.8, 1.3)
		var t := _prop(name, Vector3(p.x, -0.05, p.y), rng.randf_range(0, 360), sc, false, tree_root)
		_vis_range(t, 42.0 if low_gfx() else 95.0)
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new(); cy.radius = 0.35 * sc; cy.height = 6
		cs.shape = cy; cs.position.y = 3
		sb.add_child(cs)
		sb.add_to_group("nav")
		t.add_child(sb)
	# podrast
	for i in 600:
		var p := Vector2(rng.randf_range(-100, 100), rng.randf_range(-100, 92))
		if _dist_to_path(p) < 2.2 or p.distance_to(Vector2(0, -40)) < 14.0:
			continue
		var name: String = under[rng.randi() % under.size()]
		var big := name in ["boulder_01", "dead_tree_trunk", "tree_stump_01", "tree_stump_02"]
		var u := _prop(name, Vector3(p.x, -0.02, p.y), rng.randf_range(0, 360), rng.randf_range(0.7, 1.3), big, tree_root)
		_vis_range(u, 18.0 if low_gfx() else 40.0)

# ======================= KUĆA =======================

func _house() -> void:
	var ext := _mat("weathered_planks", 0.4, Color(0.75, 0.72, 0.7))
	var wallp := _mat("decrepit_wallpaper", 0.4)
	var plaster := _mat("worn_plaster_wall", 0.35)
	var floor_m := _mat("old_wood_floor", 0.45)
	var dirt := _mat("dirt_floor", 0.35)
	var roof := _mat("grey_roof_tiles", 0.3)
	var x0 := HOUSE_MIN.x; var x1 := HOUSE_MAX.x; var z0 := HOUSE_MIN.y; var z1 := HOUSE_MAX.y
	var door := func(c): return {"c": c, "w": 1.5, "b": 0.0, "t": 2.3}
	var win := func(c): return {"c": c, "w": 1.4, "b": 1.0, "t": 2.3}

	# podovi
	_box(Vector3(0, -3.65, -40), Vector3(20, 0.3, 20), dirt)                       # podrum
	# prizemlje: rupa za stube u podrum (x 7..9.6, z -49.7..-43)
	_box(Vector3(-1.5, -0.15, -40), Vector3(17, 0.3, 20), floor_m)                   # x -10..7
	_box(Vector3(8.3, -0.15, -36.5), Vector3(2.6, 0.3, 13), floor_m)                 # x 7..9.6, z -43..-30
	_box(Vector3(9.8, -0.15, -40), Vector3(0.4, 0.3, 20), floor_m)
	# kat: rupa za stube (x -1.4..1.4, z -49.7..-41.5)
	_box(Vector3(-5.7, 3.25, -40), Vector3(8.6, 0.3, 20), floor_m)
	_box(Vector3(5.7, 3.25, -40), Vector3(8.6, 0.3, 20), floor_m)
	_box(Vector3(0, 3.25, -35.75), Vector3(2.8, 0.3, 11.5), floor_m)
	_box(Vector3(0, 6.65, -40), Vector3(20.4, 0.3, 20.4), plaster)                    # strop kata
	# krov
	for s in [-1, 1]:
		var r := _box(Vector3(s * 5.2, 9.0, -40), Vector3(11.6, 0.3, 21.5), roof)
		r.rotation.z = s * -0.45
	_box(Vector3(0, 8.0, -29.9), Vector3(18, 2.4, 0.2), ext)
	_box(Vector3(0, 8.0, -50.1), Vector3(18, 2.4, 0.2), ext)

	# vanjski zidovi — prizemlje (y 0..3.1), kat (3.4..6.5), podrum (-3.5..-0.3)
	for lvl in [[0.0, 3.1, true], [3.4, 3.1, false]]:
		var y0: float = lvl[0]; var h: float = lvl[1]
		var south := [win.call(3.5), win.call(16.5)]
		if lvl[2]:
			south.append(door.call(10.0))
		else:
			south.append(win.call(10.0))
		_wall(Vector2(x0, z1), Vector2(x1, z1), y0, h, ext, south, 0.3)
		_wall(Vector2(x0, z0), Vector2(x1, z0), y0, h, ext, [win.call(3.5), win.call(16.5)], 0.3)
		_wall(Vector2(x0, z0), Vector2(x0, z1), y0, h, ext, [win.call(5.0), win.call(15.0)], 0.3)
		_wall(Vector2(x1, z0), Vector2(x1, z1), y0, h, ext, [win.call(5.0), win.call(15.0)], 0.3)
		# unutarnji: x=-3 i x=3 s vratima, z=-40 pregrade
		var iw: Material = wallp if lvl[2] else plaster
		_wall(Vector2(-3, z1), Vector2(-3, z0), y0, h, iw, [door.call(4.5), door.call(15.0)], 0.15)
		_wall(Vector2(3, z1), Vector2(3, z0), y0, h, iw, [door.call(4.5), door.call(15.0)], 0.15)
		_wall(Vector2(x0, -40), Vector2(-3, -40), y0, h, iw, [], 0.15)
		_wall(Vector2(3, -40), Vector2(x1, -40), y0, h, iw, [], 0.15)
	# podrum
	var stone := _mat("worn_plaster_wall", 0.3, Color(0.5, 0.48, 0.45))
	_wall(Vector2(x0, z1), Vector2(x1, z1), -3.5, 3.2, stone, [], 0.4)
	_wall(Vector2(x0, z0), Vector2(x1, z0), -3.5, 3.2, stone, [], 0.4)
	_wall(Vector2(x0, z0), Vector2(x0, z1), -3.5, 3.2, stone, [], 0.4)
	_wall(Vector2(x1, z0), Vector2(x1, z1), -3.5, 3.2, stone, [], 0.4)
	# ćelija (Damir): zid z=-38 (x -10..-3) i x=-3 (z -38..-30) s vratima
	_wall(Vector2(x0, -38), Vector2(-3, -38), -3.5, 3.2, stone, [], 0.2)
	_wall(Vector2(-3, -38), Vector2(-3, z1), -3.5, 3.2, stone, [door.call(4.0)], 0.2)
	for p in [Vector2(0, -36), Vector2(4, -42), Vector2(-5, -45)]:
		_box(Vector3(p.x, -1.9, p.y), Vector3(0.4, 3.2, 0.4), stone)

	# stube: prizemlje -> podrum, prizemlje -> kat
	_ramp(Vector3(8.3, 0.0, -43.0), Vector3(8.3, -3.5, -49.6), 2.4, floor_m)
	_ramp(Vector3(0.0, 0.0, -41.4), Vector3(0.0, 3.4, -49.6), 2.6, floor_m)
	# ograde oko otvora
	_box(Vector3(6.95, 0.5, -46.3), Vector3(0.08, 1.0, 6.6), floor_m)
	_box(Vector3(-1.45, 3.9, -45.5), Vector3(0.08, 1.0, 8.2), floor_m)
	_box(Vector3(1.45, 3.9, -45.5), Vector3(0.08, 1.0, 8.2), floor_m)

	# vrata (iid, šarka, smjer, ključ)
	_door("door_front", Vector3(-0.75, 0, -30), 0.0, "house")
	for lvl in [[0.0, "g"], [3.4, "u"]]:
		var y: float = lvl[0]; var t: String = lvl[1]
		_door("door_%s_w1" % t, Vector3(-3, y, -33.75), PI / 2, "")
		_door("door_%s_w2" % t, Vector3(-3, y, -44.25), PI / 2, "")
		_door("door_%s_e1" % t, Vector3(3, y, -35.25), -PI / 2, "")
		_door("door_%s_e2" % t, Vector3(3, y, -45.75), -PI / 2, "")
	_door("door_cell", Vector3(-3, -3.5, -33.25), PI / 2, "basement")

	# svjetla u kući (žarulje koje trepere)
	for lp in [Vector3(0, 2.8, -33), Vector3(-6.5, 2.8, -35), Vector3(6.5, 2.8, -45), Vector3(-6.5, 6.2, -35), Vector3(6.5, 6.2, -45), Vector3(0, -0.7, -45), Vector3(-6.5, -0.7, -34), Vector3(0, 6.2, -36)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.32)
		l.light_energy = 1.8
		l.omni_range = 8.5
		l.shadow_enabled = not low_gfx()
		l.light_volumetric_fog_energy = 0.8
		l.position = lp
		add_child(l)
		house_lights.append(l)
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.07; sm.height = 0.14
		bulb.mesh = sm
		var bm := StandardMaterial3D.new(); bm.emission_enabled = true; bm.emission = Color(1, 0.6, 0.3); bm.emission_energy_multiplier = 3
		bulb.material_override = bm
		l.add_child(bulb)
	# svjetlo na trijemu
	var porch := OmniLight3D.new()
	porch.light_color = Color(1, 0.75, 0.45); porch.light_energy = 1.4; porch.omni_range = 9
	porch.shadow_enabled = true; porch.position = Vector3(0, 2.7, -29.4)
	add_child(porch); house_lights.append(porch)

	_furnish()

func _door(iid: String, hinge_pos: Vector3, yaw: float, key: String) -> void:
	var hinge := Node3D.new()
	hinge.position = hinge_pos
	hinge.rotation.y = yaw
	add_child(hinge)
	var panel := AnimatableBody3D.new()
	panel.collision_layer = 4
	panel.collision_mask = 0
	panel.position = Vector3(0.75, 1.15, 0)
	hinge.add_child(panel)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.48, 2.28, 0.07)
	mi.mesh = bm
	mi.material_override = _mat("old_wood_floor", 0.8, Color(0.55, 0.42, 0.32))
	panel.add_child(mi)
	var knob := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.04; sm.height = 0.08
	knob.mesh = sm; knob.position = Vector3(0.6, -0.1, 0.06)
	knob.material_override = Humanoid.mat(Color(0.6, 0.5, 0.2), 0.3)
	panel.add_child(knob)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = bm.size
	cs.shape = sh
	panel.add_child(cs)
	_make_inter(iid, panel, "door", Vector3(1.5, 2.3, 0.3), Vector3.ZERO)
	inter[iid]["hinge"] = hinge
	inter[iid]["base_yaw"] = yaw
	inter[iid]["open"] = false
	inter[iid]["locked"] = key != ""
	inter[iid]["key"] = key
	doors.append(iid)

func _furnish() -> void:
	# prizemlje — dnevna (JZ)
	_prop("Sofa_01", Vector3(-9.0, 0, -35), 90, 1.0, true)
	_prop("ArmChair_01", Vector3(-5.5, 0, -31.5), 200, 1.0, true)
	_prop("Rockingchair_01", Vector3(-4.3, 0, -38.6), 225, 1.0, true)
	_prop("television_02", Vector3(-5.0, 0, -36.0), -90, 1.0, true)
	_prop("vintage_grandfather_clock_01", Vector3(-9.5, 0, -39.4), 90, 1.0, true)
	# blagovaonica (SZ)
	_prop("dining_table", Vector3(-6.5, 0, -45), 0, 1.0, true)
	_prop("WoodenChair_01", Vector3(-6.5, 0, -43.6), 180, 1.0)
	_prop("painted_wooden_chair_01", Vector3(-6.5, 0, -46.5), 0, 1.0)
	_prop("painted_wooden_cabinet", Vector3(-9.5, 0, -48.5), 90, 1.0, true)
	# radna soba (JI)
	_prop("wooden_bookshelf_worn", Vector3(9.6, 0, -35), -90, 1.0, true)
	_prop("WoodenTable_01", Vector3(6.0, 0, -32.5), 0, 1.0, true)
	_prop("vintage_oil_lamp", Vector3(6.0, 0.78, -32.5), 0, 1.0)
	_prop("portable_cassette_player", Vector3(5.6, 0.78, -32.3), 30, 1.0)
	# kuhinja (SI)
	_prop("worn_metal_rack", Vector3(5.0, 0, -49.5), 0, 1.0, true)
	_prop("drawer_cabinet", Vector3(3.8, 0, -42.0), 90, 1.0, true)
	_prop("Barrel_01", Vector3(9.3, 0, -41.0), 0, 1.0, true)
	# hodnik
	_prop("GothicCabinet_01", Vector3(-2.5, 0, -38.5), 90, 1.0, true)
	# kat — Željkova soba (JZ)
	_prop("GothicBed_01", Vector3(-7.0, 3.4, -35.5), 90, 1.0, true)
	_prop("ClassicNightstand_01", Vector3(-9.4, 3.4, -38.6), 90, 1.0, true)
	_prop("brass_candleholders", Vector3(-9.4, 4.0, -38.6), 0, 1.0)
	_prop("GothicCabinet_01", Vector3(-4.0, 3.4, -31.0), 180, 1.0, true)
	# kat — dječja soba (SZ)
	_prop("old_bed_frame", Vector3(-7.0, 3.4, -46.0), 90, 1.0, true)
	_prop("rubber_duck_toy", Vector3(-6.0, 3.4, -43.0), 40, 1.5)
	_prop("wheelchair_01", Vector3(-4.2, 3.4, -48.6), 150, 1.0, true)
	_prop("vintage_suitcase", Vector3(-9.3, 3.4, -41.5), 20, 1.0)
	# kat — ostava (JI) i kupaonica/smeće (SI)
	_prop("wooden_crate_01", Vector3(8.5, 3.4, -32.0), 10, 1.0, true)
	_prop("wooden_barrels_01", Vector3(8.0, 3.4, -38.0), 0, 1.0, true)
	_prop("old_military_crate", Vector3(5.0, 3.4, -38.8), 0, 1.0, true)
	_prop("worn_metal_rack", Vector3(9.4, 3.4, -47.0), -90, 1.0, true)
	_prop("painted_wooden_shelves", Vector3(4.0, 3.4, -49.4), 0, 1.0, true)
	# podrum
	_prop("worn_metal_rack", Vector3(9.5, -3.5, -33.0), -90, 1.0, true)
	_prop("worn_metal_rack", Vector3(4.0, -3.5, -30.6), 180, 1.0, true)
	_prop("Barrel_01", Vector3(-1.0, -3.5, -49.0), 0, 1.0, true)
	_prop("wooden_barrels_01", Vector3(-8.0, -3.5, -48.0), 30, 1.0, true)
	_prop("portable_generator", Vector3(2.0, -3.5, -48.8), 0, 1.0, true)
	_prop("vintage_suitcase", Vector3(-9.2, -3.5, -31.0), 60, 1.0)
	_prop("rubber_duck_toy", Vector3(-6.4, -3.5, -35.8), 200, 1.5)

func _estate() -> void:
	# šupa (JI od kuće)
	var planks := _mat("weathered_planks", 0.5, Color(0.6, 0.55, 0.5))
	var sx := 19.0; var sz := -24.0
	_wall(Vector2(sx - 3, sz - 2.5), Vector2(sx + 3, sz - 2.5), 0, 2.6, planks, [], 0.15)
	_wall(Vector2(sx - 3, sz - 2.5), Vector2(sx - 3, sz + 2.5), 0, 2.6, planks, [], 0.15)
	_wall(Vector2(sx + 3, sz - 2.5), Vector2(sx + 3, sz + 2.5), 0, 2.6, planks, [], 0.15)
	_wall(Vector2(sx - 3, sz + 2.5), Vector2(sx + 3, sz + 2.5), 0, 2.6, planks, [{"c": 3.0, "w": 1.6, "b": 0.0, "t": 2.2}], 0.15)
	var r := _box(Vector3(sx, 2.75, sz), Vector3(6.6, 0.15, 5.6), planks)
	r.rotation.x = 0.08
	_prop("old_military_crate", Vector3(sx + 1.8, 0, sz - 1.6), 0, 1.0, true)
	_prop("wooden_barrels_01", Vector3(sx - 2.0, 0, sz - 1.5), 0, 1.0, true)
	_prop("rusted_spade_01", Vector3(sx - 2.6, 0, sz + 1.0), 0, 1.0)
	_prop("Lantern_01", Vector3(sx + 1.8, 0.72, sz - 1.3), 0, 1.0)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1, 0.6, 0.3); lamp.light_energy = 0.8; lamp.omni_range = 5
	lamp.shadow_enabled = true; lamp.position = Vector3(sx + 1.8, 1.1, sz - 1.3)
	add_child(lamp)
	# dvorište
	_prop("stone_fire_pit", Vector3(-15, 0, -22), 0, 1.0, true)
	_prop("wooden_picnic_table", Vector3(-13, 0, -17), 30, 1.0, true)
	_prop("wooden_bucket_01", Vector3(-11.5, 0, -27), 0, 1.0)
	_prop("wooden_ladder", Vector3(-10.4, 0, -44), 90, 1.0)
	_prop("Barrel_01", Vector3(11, 0, -31), 0, 1.0, true)
	_prop("hatchet", Vector3(-14.4, 0.05, -21.5), 70, 1.0)
	_prop("tree_stump_01", Vector3(-17, 0, -26), 0, 1.0, true)

# ======================= PRIČA, PREDMETI =======================

const NOTES := {
	"note_1": "Ako ovo netko nađe — nemojte ići do kuće.\nOn me gleda kroz prozor dok spavam.\nRekao je da sad živim kod njega.\n\n— D.",
	"note_2": "NESTAO\n\nDAMIR\n\nZadnji put viđen u subotu navečer kod autobusne stanice.\nNosio je crvenu majicu.\nSvaka informacija pomaže.",
	"note_3": "Stalno plače. I mama je plakala, prvih dana.\nPa je prestala.\nI on će prestati. Svi prestanu.\n\n— Ž.",
	"note_4": "(dječji crtež: velika kuća, mali dječak u podrumu,\na na prozoru visok čovjek s preširokim osmijehom.\nIspod piše: ŽELJKO NE SPAVA.)",
	"note_5": "Ključ od kuće ostavljam u šupi. Nitko ne dolazi ovamo.\nA ako i dođe — šuma ih vrati meni.\n\n— Ž.",
	"note_6": "DNEVNIK — 14. studeni\nKuća je opet puna. Čujem ga dolje kako zove braću.\nRekao sam mu da braća ne dolaze.\nAko dođu, spremio sam im sobe.\n\nKljuč od podruma nosim gore, uz krevet. Uvijek uz sebe.",
	"note_7": "Brate, znao sam da ćete doći.\nOn se vraća svaku noć kad se svjetla ugase.\nKad se ugase — TRČITE.\n\n— Damir",
}

func _story_items() -> void:
	_note("note_1", Vector3(3.3, 1.5, 79.0), 0.0)
	_note("note_2", Vector3(-6.5, 1.6, 52.5), 0.0)
	_note("note_3", Vector3(3.2, 1.4, 30.5), 0.0)
	_note("note_4", Vector3(9.3, 1.5, 15.0), 0.0)
	_note("note_5", Vector3(19.0, 0.75, -25.6), 0.0, true)
	_note("note_6", Vector3(-6.5, 0.8, -45.2), 0.0, true)
	_note("note_7", Vector3(-9.6, -2.0, -34.0), PI / 2)
	_key("key_house", "house", Vector3(20.8, 0.72, -25.6))
	_key("key_basement", "basement", Vector3(-9.4, 4.05, -38.4))
	var bats := [Vector3(-4, 0.05, 63), Vector3(5, 0.05, 20), Vector3(17.5, 0.75, -25.4), Vector3(4.0, 0.9, -42.0), Vector3(8.4, 4.1, -32.0), Vector3(4.0, -2.9, -30.8)]
	for i in bats.size():
		_battery("battery_%d" % i, bats[i])

func _note(iid: String, pos: Vector3, yaw: float, flat := false) -> void:
	var paper := MeshInstance3D.new()
	var q := BoxMesh.new(); q.size = Vector3(0.3, 0.4, 0.01) if not flat else Vector3(0.3, 0.01, 0.4)
	paper.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.82, 0.7) if iid != "note_2" else Color(0.9, 0.9, 0.9)
	m.emission_enabled = true; m.emission = Color(0.2, 0.19, 0.15); m.emission_energy_multiplier = 0.3
	paper.material_override = m
	paper.position = pos
	paper.rotation.y = yaw
	add_child(paper)
	if iid == "note_2":
		# poster s Damirovim licem
		var face := MeshInstance3D.new()
		var fq := QuadMesh.new(); fq.size = Vector2(0.22, 0.22)
		face.mesh = fq
		var fm := StandardMaterial3D.new(); fm.albedo_texture = Faces.get_face("damir")
		face.material_override = fm
		face.position = Vector3(0, 0.04, 0.008)
		paper.add_child(face)
	_make_inter(iid, paper, "note", Vector3(0.5, 0.6, 0.3), Vector3.ZERO)

func _key(iid: String, key: String, pos: Vector3) -> void:
	var k := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.025; tm.outer_radius = 0.045
	k.mesh = tm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.85, 0.7, 0.3); m.metallic = 1.0; m.roughness = 0.3
	m.emission_enabled = true; m.emission = Color(0.4, 0.3, 0.1); m.emission_energy_multiplier = 0.6
	k.material_override = m
	var shaft := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.12, 0.012, 0.02)
	shaft.mesh = bm; shaft.position.x = 0.1; shaft.material_override = m
	k.add_child(shaft)
	k.position = pos
	add_child(k)
	_make_inter(iid, k, "key", Vector3(0.4, 0.4, 0.4), Vector3.ZERO)
	inter[iid]["key"] = key

func _battery(iid: String, pos: Vector3) -> void:
	var b := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.03; cm.bottom_radius = 0.03; cm.height = 0.1
	b.mesh = cm
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.1, 0.5, 0.2)
	m.emission_enabled = true; m.emission = Color(0.05, 0.3, 0.1); m.emission_energy_multiplier = 0.8
	b.material_override = m
	b.position = pos
	add_child(b)
	_make_inter(iid, b, "battery", Vector3(0.35, 0.35, 0.35), Vector3.ZERO)

func _make_inter(iid: String, node: Node3D, type: String, size: Vector3, offset: Vector3) -> void:
	var area := Area3D.new()
	area.collision_layer = 16
	area.collision_mask = 0
	area.monitoring = false
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = size
	cs.shape = sh
	cs.position = offset
	area.add_child(cs)
	node.add_child(area)
	area.set_meta("iid", iid)
	node.set_meta("iid", iid)
	inter[iid] = {"node": node, "type": type, "taken": false}

func find_interactable(col: Object) -> Node:
	var n := col as Node
	while n:
		if n.has_meta("iid"):
			var iid: String = n.get_meta("iid")
			if inter.has(iid) and not inter[iid]["taken"]:
				return inter[iid]["node"]
			return null
		n = n.get_parent()
	return null

func interact_prompt(node: Node) -> String:
	var e: Dictionary = inter[node.get_meta("iid")]
	match e["type"]:
		"door":
			if e["locked"]:
				return "[E] Otključaj" if keys.get(e["key"], false) else "Zaključano"
			return "[E] Zatvori" if e["open"] else "[E] Otvori"
		"note": return "[E] Čitaj"
		"key": return "[E] Uzmi ključ " + ("od kuće" if e["key"] == "house" else "od podruma")
		"battery": return "[E] Uzmi bateriju"
		"damir":
			if damir.state == 0:
				return "[E] Drži — odveži Damira"
			return ""
	return ""

func interact_hold(node: Node) -> float:
	var e: Dictionary = inter[node.get_meta("iid")]
	if e["type"] == "damir":
		return 4.0
	if e["type"] == "door" and e["locked"] and keys.get(e["key"], false):
		return 1.2
	return 0.0

@rpc("any_peer", "call_local", "reliable")
func request_interact(iid: String) -> void:
	if not multiplayer.is_server() or not inter.has(iid):
		return
	var by := multiplayer.get_remote_sender_id()
	if by == 0:
		by = 1
	var e: Dictionary = inter[iid]
	if e["taken"]:
		return
	match e["type"]:
		"note":
			if by == 1:
				show_note(iid)
			else:
				show_note.rpc_id(by, iid)
		"door":
			if e["locked"]:
				if keys.get(e["key"], false):
					_bcast("apply", [iid, "unlock", by])
				else:
					_bcast("apply", [iid, "locked", by])
				return
			_bcast("apply", [iid, "close" if e["open"] else "open", by])
			noises.append([e["node"].global_position, 12.0])
		"key", "battery":
			_bcast("apply", [iid, "take", by])
		"damir":
			if damir.state == 0:
				_bcast("apply", [iid, "free", by])

@rpc("authority", "call_local", "reliable")
func apply(iid: String, what: String, by: int) -> void:
	var e: Dictionary = inter[iid]
	var me := multiplayer.get_unique_id()
	match what:
		"open":
			_set_door(iid, true, true)
		"close":
			_set_door(iid, false, true)
		"slam":
			_set_door(iid, false, false)
			Sfx.play_at("slam", e["node"].global_position, 6.0)
		"locked":
			Sfx.play_at("locked", e["node"].global_position, 0.0)
			if iid == "door_cell" and me == by:
				_flash_obj()
		"unlock":
			e["locked"] = false
			Sfx.play_at("locked", e["node"].global_position, 0.0, 1.4)
			_set_door(iid, true, true)
			if iid == "door_front":
				_set_act(2)
		"take":
			_take_visual(iid)
			Sfx.play_at("pickup", e["node"].global_position, -2.0)
			if e["type"] == "key":
				keys[e["key"]] = true
				if e["key"] == "basement" and me == by:
					_start_scare("turn_around")
			elif e["type"] == "battery" and me == by:
				var lp := local_player()
				if lp:
					lp.add_battery(0.5)
		"free":
			damir.state = 1
			_set_act(3)
			_ambush()

func _take_visual(iid: String) -> void:
	var e: Dictionary = inter[iid]
	e["taken"] = true
	(e["node"] as Node3D).visible = false

func _set_door(iid: String, open: bool, sound: bool) -> void:
	var e: Dictionary = inter[iid]
	e["open"] = open
	var hinge: Node3D = e["hinge"]
	var target: float = e["base_yaw"] + (-1.75 if open else 0.0)
	var tw := create_tween()
	tw.tween_property(hinge, "rotation:y", target, 0.6 if sound else 0.25).set_trans(Tween.TRANS_SINE)
	if sound:
		Sfx.play_at("creak", hinge.global_position, -4.0, randf_range(0.8, 1.2))

func doors_near(pos: Vector3, dist: float) -> Array:
	var out := []
	for iid in doors:
		var e: Dictionary = inter[iid]
		if not e["open"] and not e["locked"] and (e["node"] as Node3D).global_position.distance_to(pos + Vector3(0, 1.1, 0)) < dist:
			out.append(iid)
	return out

func npc_open_door(iid: String) -> void:
	if multiplayer.is_server() and not inter[iid]["open"]:
		_bcast("apply", [iid, "open", 0])
		Sfx.play_at("slam", inter[iid]["node"].global_position, 0.0, 0.8)

func consume_noise(pos: Vector3) -> Vector3:
	for n in noises:
		if pos.distance_to(n[0]) < n[1]:
			noises.erase(n)
			return n[0]
	if noises.size() > 6:
		noises.clear()
	return Vector3.INF

func patrol_points() -> Array:
	if act <= 1:
		return [Vector3(0, 0, -27), Vector3(14, 0, -28), Vector3(18, 0, -19), Vector3(-15, 0, -24), Vector3(-14, 0, -46), Vector3(13, 0, -50), Vector3(0, 0, -55), Vector3(-3, 0, -18), Vector3(6, 0, -12)]
	if act == 2:
		return [Vector3(0, 0, -35), Vector3(-6.5, 0, -34), Vector3(-6.5, 0, -45), Vector3(6.5, 0, -34), Vector3(6.5, 0, -46), Vector3(-6.5, 3.4, -35), Vector3(-6.5, 3.4, -45), Vector3(6.5, 3.4, -35), Vector3(6.5, 3.4, -45), Vector3(2.0, 3.4, -36), Vector3(5, -3.5, -40), Vector3(0, -3.5, -33), Vector3(0, 0, -25)]
	return [Vector3(0, 0, -20), Vector3(5, 0, 10), Vector3(-6, 0, 45), Vector3(2, 0, 30)]

func _set_act(a: int) -> void:
	if a <= act:
		return
	act = a
	if a == 1 and local_player():
		pass

func local_player() -> Node:
	return players_root.get_node_or_null(str(multiplayer.get_unique_id())) if players_root else null

# ======================= DOGAĐAJI (server) =======================

func _process(delta: float) -> void:
	time_t += delta
	_net_tick(delta)
	_update_hud(delta)
	_update_scares(delta)
	_update_lights(delta)
	if not multiplayer.is_server() or game_ended:
		return
	var plist := get_tree().get_nodes_in_group("players")
	if plist.is_empty():
		return
	# prijelazi činova
	if act == 0:
		for p in plist:
			if p.global_position.distance_to(Vector3(0, 0, -40)) < 34.0:
				_bcast("set_act_rpc", [1])
				break
	if act == 2 and not house_entered:
		for p in plist:
			var g: Vector3 = p.global_position
			if g.x > -9.5 and g.x < 9.5 and g.z < -33.0 and g.z > -49.5 and g.y > -1.0:
				house_entered = true
				get_tree().create_timer(1.5).timeout.connect(func():
					_bcast("apply", ["door_front", "slam", 0])
					_bcast("flicker_all", [2.0]))
				break
	# pobjeda: Damir i barem jedan igrač na cesti
	if act == 3 and damir.global_position.z > 88.0:
		for p in plist:
			if not p.downed and p.global_position.z > 86.0:
				_bcast("end_game", [true])
				return
	# poraz: svi pali
	var all_down := true
	for p in plist:
		if not p.downed:
			all_down = false
	if all_down:
		_bcast("end_game", [false])

@rpc("authority", "call_local", "reliable")
func set_act_rpc(a: int) -> void:
	_set_act(a)

func _ambush() -> void:
	_set_blackout(true)
	Sfx.play("boom", 2.0)
	Sfx.play_at("screech", Vector3(8.3, 0.5, -42), 6.0, 0.7, 60.0)
	var lp := local_player()
	if lp:
		lp.shake = 1.2
	if multiplayer.is_server():
		get_tree().create_timer(2.5).timeout.connect(func(): zeljko.ambush(Vector3(8.3, 0.0, -41.5), PI))

func _set_blackout(v: bool) -> void:
	blackout = v
	for l in house_lights:
		l.visible = not v

@rpc("authority", "call_local", "reliable")
func flicker_all(sec: float) -> void:
	var t := sec
	var tw := create_tween()
	for i in int(sec * 8):
		tw.tween_callback(func():
			for l in house_lights:
				l.visible = (not blackout) and randf() > 0.5)
		tw.tween_interval(0.12)
	tw.tween_callback(func():
		for l in house_lights:
			l.visible = not blackout)
	Sfx.play("stinger", -4.0)
	var lp := local_player()
	if lp:
		lp.flicker = 1.0
		get_tree().create_timer(t).timeout.connect(func(): if is_instance_valid(lp): lp.flicker = 0.0)

@rpc("any_peer", "call_local", "reliable")
func request_revive(target: int) -> void:
	if not multiplayer.is_server():
		return
	var by := multiplayer.get_remote_sender_id()
	if by == 0: by = 1
	var a := players_root.get_node_or_null(str(by))
	var b := players_root.get_node_or_null(str(target))
	if a and b and b.downed and not a.downed and a.global_position.distance_to(b.global_position) < 3.0:
		_bcast("player_downed", [target, false])

@rpc("authority", "call_local", "reliable")
func on_chase_start(who: int) -> void:
	if who == multiplayer.get_unique_id():
		chased_local = true
		Sfx.play("stinger", -2.0)
		var lp := local_player()
		if lp: lp.shake = 0.4

@rpc("authority", "call_local", "reliable")
func on_chase_end() -> void:
	chased_local = false

@rpc("authority", "call_local", "reliable")
func on_player_caught(who: int) -> void:
	if who == multiplayer.get_unique_id():
		chased_local = false
		_jumpscare(1.3)

func on_local_downed(v: bool) -> void:
	red.visible = v
	down_lbl.visible = v

@rpc("authority", "call_local", "reliable")
func end_game(won: bool) -> void:
	if game_ended:
		return
	game_ended = true
	act = 4
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	big_lbl.visible = true
	fade.visible = true
	var tw := create_tween()
	fade.modulate.a = 0
	tw.tween_property(fade, "modulate:a", 1.0, 2.0)
	if won:
		big_lbl.text = "Izašli ste na cestu.\nDamir drhti, ali živ je.\n\nIza vas, na rubu šume, netko stoji i maše.\n\nKRAJ — EPIZODA 1"
	else:
		big_lbl.text = "Oboje ste pali.\n\nŽeljko sad ima tri brata.\nSobe su već spremne.\n\n(ponovno za 8 sekundi)"
		Sfx.play("boom", 0.0)
	if multiplayer.is_server():
		get_tree().create_timer(16.0 if won else 8.0).timeout.connect(func():
			if won:
				_bcast("back_to_menu")
			else:
				_bcast("restart"))

@rpc("authority", "call_local", "reliable")
func restart() -> void:
	Net.restarting = true
	get_tree().reload_current_scene()

@rpc("authority", "call_local", "reliable")
func back_to_menu() -> void:
	if Net.dedicated:
		get_tree().create_timer(1.0).timeout.connect(func(): get_tree().reload_current_scene())
		return
	Net.leave("Hvala na igranju.")

# ======================= JUMPSCAREOVI (lokalno) =======================

func _start_scare(kind: String) -> void:
	if scares_done.has(kind):
		return
	scares_done[kind] = true
	var lp := local_player()
	if lp == null:
		return
	if phantom:
		phantom.queue_free()
	phantom = Humanoid.new()
	phantom.setup("zeljko")
	add_child(phantom)
	phantom_mode = kind
	phantom_t = 0.0
	var fwd: Vector3 = -lp.global_transform.basis.z
	var side: Vector3 = lp.global_transform.basis.x
	match kind:
		"glimpse":
			phantom.global_position = lp.global_position + fwd * 24.0 + side * 7.0
		"cross":
			phantom.global_position = lp.global_position + fwd * 13.0 - side * 9.0
			phantom_vel = side * 10.0
			phantom.look_at(phantom.global_position + phantom_vel, Vector3.UP, true)
			Sfx.play_at("heavy_step", phantom.global_position, 4.0)
			Sfx.play("boom", -2.0)
		"turn_around":
			phantom.global_position = lp.global_position - fwd * 1.1
		"window":
			phantom.global_position = Vector3(11.2, 3.4, -45.0)
	phantom.global_position.y = maxf(phantom.global_position.y, 0.0) if kind != "turn_around" else lp.global_position.y
	if kind != "cross":
		var lookp: Vector3 = lp.global_position
		lookp.y = phantom.global_position.y
		phantom.look_at(lookp, Vector3.UP, true)

func _update_scares(delta: float) -> void:
	var lp := local_player()
	if lp == null or game_ended:
		return
	var pos: Vector3 = lp.global_position
	# okidači
	if act == 0 and pos.z < 60.0 and pos.z > 40.0:
		_start_scare("glimpse")
	if act == 0 and pos.z < 22.0 and pos.z > 5.0:
		_start_scare("cross")
	if act >= 2 and pos.y > 3.0 and pos.x > 3.5 and pos.z < -41.0:
		_start_scare("window")

	if phantom:
		phantom_t += delta
		var cam: Camera3D = get_viewport().get_camera_3d()
		var to: Vector3 = (phantom.global_position + Vector3(0, 1.6, 0)) - cam.global_position
		var looking: bool = (-cam.global_transform.basis.z).dot(to.normalized()) > 0.93
		match phantom_mode:
			"glimpse", "window":
				phantom.animate(0.0, delta)
				if looking and phantom_t > 0.3:
					phantom_mode = "vanish"
					phantom_t = 0.0
					Sfx.play("stinger", -3.0)
					lp.flicker = 1.0
				elif phantom_t > 14.0:
					_kill_phantom()
			"vanish":
				if phantom_t > 0.35:
					_kill_phantom()
					get_tree().create_timer(1.0).timeout.connect(func(): if is_instance_valid(lp): lp.flicker = 0.0)
			"cross":
				phantom.global_position += phantom_vel * delta
				phantom.animate(9.0, delta)
				if phantom_t > 2.2:
					_kill_phantom()
			"turn_around":
				phantom.animate(0.0, delta)
				if (-cam.global_transform.basis.z).dot(to.normalized()) > 0.55 and phantom_t > 0.4:
					_jumpscare(1.1)
					_kill_phantom()
				elif phantom_t > 15.0:
					_kill_phantom()

	# nasumični događaji u kući
	if act >= 2:
		random_ev_t -= delta
		if random_ev_t <= 0.0:
			random_ev_t = randf_range(35.0, 70.0)
			var behind: Vector3 = pos + lp.global_transform.basis.z * 3.0 + Vector3(0, 1.5, 0)
			match randi() % 4:
				0: Sfx.play_at("knock", behind + Vector3(0, 0, 2), 2.0)
				1: Sfx.play_at("whisper", behind, 4.0, 0.7)
				2: Sfx.play_at("creak", behind, 2.0, 0.6)
				3:
					lp.flicker = 1.0
					get_tree().create_timer(1.5).timeout.connect(func(): if is_instance_valid(lp): lp.flicker = 0.0)
	# Željko blizu: svjetiljka treperi, otkucaji srca
	if zeljko:
		var d: float = zeljko.global_position.distance_to(pos)
		if d < 10.0 and lp.flicker < 0.5 and phantom == null:
			lp.flicker = clampf(1.0 - d / 10.0, 0.0, 0.8)
		elif d >= 10.0 and lp.flicker > 0.0 and lp.flicker < 0.85 and phantom == null:
			lp.flicker = 0.0
		var hv := clampf(1.0 - d / 18.0, 0.0, 1.0)
		heart.volume_db = linear_to_db(maxf(hv, 0.001)) + 2.0
		heart.pitch_scale = 0.9 + hv * 0.5
		var cv := 1.0 if chased_local or (zeljko.state == 2 and d < 20.0) else 0.0
		chase_music.volume_db = lerpf(chase_music.volume_db, -4.0 if cv > 0.5 else -60.0, delta * (3.0 if cv > 0.5 else 0.6))
		vhs_mat.set_shader_parameter("intensity", 0.35 + hv * 0.8 + scare_t * 2.0)

func _kill_phantom() -> void:
	if phantom:
		phantom.queue_free()
	phantom = null
	phantom_mode = ""

func _jumpscare(sec: float) -> void:
	scare_t = sec
	scare_rect.visible = true
	Sfx.play("screech", 6.0)
	Sfx.play("boom", 0.0)
	var lp := local_player()
	if lp:
		lp.shake = 1.5

func _update_lights(delta: float) -> void:
	if blackout:
		return
	for i in house_lights.size():
		var l := house_lights[i]
		var n := sin(time_t * (3.0 + i) + i * 7.0) + sin(time_t * 17.0 + i)
		l.light_energy = 1.8 if n > -1.6 else 0.15

# ======================= HUD =======================

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	# VHS post-process
	var vhs := ColorRect.new()
	vhs.set_anchors_preset(Control.PRESET_FULL_RECT)
	vhs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vhs_mat = ShaderMaterial.new()
	vhs_mat.shader = load("res://shaders/vhs.gdshader")
	vhs.material = vhs_mat
	hud.add_child(vhs)

	red = ColorRect.new()
	red.set_anchors_preset(Control.PRESET_FULL_RECT)
	red.color = Color(0.4, 0, 0, 0.45)
	red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	red.visible = false
	hud.add_child(red)
	down_lbl = _label("Željko te uhvatio.\nČekaj da te prijatelj podigne (drži E kraj tebe).", 22, Color(1, 0.8, 0.8))
	down_lbl.set_anchors_preset(Control.PRESET_CENTER)
	down_lbl.position = Vector2(-300, 120)
	down_lbl.custom_minimum_size = Vector2(600, 0)
	down_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	down_lbl.visible = false
	hud.add_child(down_lbl)

	var dot := ColorRect.new()
	dot.size = Vector2(3, 3)
	dot.color = Color(1, 1, 1, 0.5)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position = Vector2(-1.5, -1.5)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dot)

	prompt_lbl = _label("", 18, Color(0.9, 0.9, 0.85))
	prompt_lbl.set_anchors_preset(Control.PRESET_CENTER)
	prompt_lbl.position = Vector2(-250, 30)
	prompt_lbl.custom_minimum_size = Vector2(500, 0)
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(prompt_lbl)
	prog = ProgressBar.new()
	prog.set_anchors_preset(Control.PRESET_CENTER)
	prog.position = Vector2(-80, 62)
	prog.size = Vector2(160, 8)
	prog.show_percentage = false
	prog.max_value = 1.0
	prog.visible = false
	hud.add_child(prog)

	obj_lbl = _label("", 18, Color(0.85, 0.85, 0.8))
	obj_lbl.position = Vector2(34, 30)
	hud.add_child(obj_lbl)
	rec_lbl = _label("", 16, Color(1, 1, 1, 0.8))
	rec_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	rec_lbl.position = Vector2(-230, 26)
	hud.add_child(rec_lbl)

	var bars := VBoxContainer.new()
	bars.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bars.position = Vector2(34, -70)
	hud.add_child(bars)
	bat_bar = _bar(Color(0.9, 0.85, 0.5)); bars.add_child(bat_bar)
	sta_bar = _bar(Color(0.6, 0.8, 0.9)); bars.add_child(sta_bar)

	note_panel = PanelContainer.new()
	note_panel.set_anchors_preset(Control.PRESET_CENTER)
	note_panel.position = Vector2(-260, -190)
	note_panel.custom_minimum_size = Vector2(520, 380)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.82, 0.78, 0.66)
	sb.set_content_margin_all(28)
	note_panel.add_theme_stylebox_override("panel", sb)
	note_lbl = _label("", 19, Color(0.12, 0.08, 0.05))
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_panel.add_child(note_lbl)
	note_panel.visible = false
	hud.add_child(note_panel)

	scare_rect = TextureRect.new()
	scare_rect.texture = Faces.get_face("zeljko")
	scare_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scare_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scare_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	scare_rect.pivot_offset = Vector2(640, 360)
	scare_rect.visible = false
	scare_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(scare_rect)

	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.visible = false
	hud.add_child(fade)
	big_lbl = _label("", 26, Color(0.9, 0.85, 0.8))
	big_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	big_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	big_lbl.visible = false
	hud.add_child(big_lbl)

	menu = VBoxContainer.new()
	menu.set_anchors_preset(Control.PRESET_CENTER)
	menu.position = Vector2(-120, -60)
	menu.custom_minimum_size = Vector2(240, 0)
	var b1 := Button.new(); b1.text = "NASTAVI"; b1.pressed.connect(func(): menu.visible = false; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	var b2 := Button.new(); b2.text = "IZAĐI U IZBORNIK"; b2.pressed.connect(func(): Net.leave(""))
	menu.add_child(b1); menu.add_child(b2)
	menu.visible = false
	hud.add_child(menu)

func _label(t: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _bar(col: Color) -> ProgressBar:
	var p := ProgressBar.new()
	p.custom_minimum_size = Vector2(140, 5)
	p.show_percentage = false
	p.max_value = 1.0
	var f := StyleBoxFlat.new(); f.bg_color = col
	var b := StyleBoxFlat.new(); b.bg_color = Color(0, 0, 0, 0.4)
	p.add_theme_stylebox_override("fill", f)
	p.add_theme_stylebox_override("background", b)
	p.modulate.a = 0.6
	return p

func hud_prompt(t: String, progress: float) -> void:
	prompt_lbl.text = t
	prog.visible = progress > 0.0
	prog.value = progress

func menu_open() -> bool:
	return menu.visible or note_panel.visible

@rpc("authority", "call_remote", "reliable")
func show_note(iid: String) -> void:
	note_lbl.text = NOTES.get(iid, "")
	note_panel.visible = true
	Sfx.play("pickup", -8.0, 0.6)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if note_panel.visible:
			note_panel.visible = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif not game_ended:
			menu.visible = not menu.visible
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu.visible else Input.MOUSE_MODE_CAPTURED
	elif note_panel.visible and (event.is_action_pressed("interact") or (event is InputEventMouseButton and event.pressed)):
		note_panel.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()

func _objective() -> String:
	match act:
		0: return "Pronađite Damira. Pratite stazu kroz šumu."
		1:
			if keys.get("house", false):
				return "Otključajte ulazna vrata kuće."
			return "Kuća je zaključana. Potražite ključ na imanju."
		2:
			if keys.get("basement", false):
				return "Oslobodite Damira u podrumu."
			return "Pronađite Damira. Slušajte... Podrum je zaključan — ključ je negdje u kući."
		3: return "BJEŽITE! Vratite se stazom do ceste — s Damirom!"
	return ""

func _flash_obj() -> void:
	obj_flash = 2.0

func _update_hud(delta: float) -> void:
	var o := _objective()
	if o != last_obj:
		last_obj = o
		obj_flash = 3.0
		if o != "" and time_t > 1.0:
			Sfx.play("pickup", -10.0, 0.5)
	obj_flash = maxf(obj_flash - delta, 0.0)
	obj_lbl.text = o
	obj_lbl.modulate = Color(1, 0.6 + 0.4 * (1.0 - fmod(obj_flash * 2.0, 1.0)), 0.6, 1) if obj_flash > 0.0 else Color(1, 1, 1, 0.75)
	var secs := int(time_t)
	rec_lbl.text = ("● REC  " if fmod(time_t, 1.0) < 0.6 else "     REC  ") + "%02d:%02d:%02d\nPROS 17 1997" % [secs / 3600, (secs / 60) % 60, secs % 60]
	var lp := local_player()
	if lp:
		bat_bar.value = lp.battery
		sta_bar.value = lp.stamina
		sta_bar.visible = lp.stamina < 0.99
	if scare_t > 0.0:
		scare_t -= delta
		var k := 1.0 - clampf(scare_t / 1.2, 0.0, 1.0)
		scare_rect.scale = Vector2.ONE * (1.0 + k * 0.6)
		scare_rect.position = Vector2(randf_range(-30, 30), randf_range(-30, 30))
		scare_rect.modulate = Color(1, 0.6 + randf() * 0.4, 0.6, 1.0)
		if scare_t <= 0.0:
			scare_rect.visible = false

# ======================= AUDIO, INTRO, NAV =======================

func _audio() -> void:
	var wind := AudioStreamPlayer.new()
	wind.stream = Sfx.get_stream("wind"); wind.volume_db = -10; wind.autoplay = true
	add_child(wind)
	var drone := AudioStreamPlayer.new()
	drone.stream = Sfx.get_stream("drone"); drone.volume_db = -12; drone.autoplay = true
	add_child(drone)
	heart = AudioStreamPlayer.new()
	var hb: AudioStreamWAV = (Sfx.get_stream("heartbeat") as AudioStreamWAV).duplicate()
	hb.loop_mode = AudioStreamWAV.LOOP_FORWARD
	hb.loop_end = hb.data.size() / 2
	heart.stream = hb; heart.volume_db = -60; heart.autoplay = true
	add_child(heart)
	chase_music = AudioStreamPlayer.new()
	var st: AudioStreamWAV = (Sfx.get_stream("stinger") as AudioStreamWAV).duplicate()
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_end = st.data.size() / 2
	chase_music.stream = st; chase_music.volume_db = -60; chase_music.autoplay = true; chase_music.pitch_scale = 1.4
	add_child(chase_music)

func _intro() -> void:
	fade.visible = true
	big_lbl.visible = true
	big_lbl.text = "Damir se nije vratio kući.\n\nZadnji signal njegovog mobitela: šuma iznad sela,\nkod stare kuće na brdu.\n\nKombi se pokvario na cesti. Dalje idete pješice."
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(fade, "modulate:a", 0.0, 2.5)
	tw.parallel().tween_property(big_lbl, "modulate:a", 0.0, 1.5)
	tw.tween_callback(func():
		fade.visible = false; big_lbl.visible = false
		fade.modulate.a = 1.0; big_lbl.modulate.a = 1.0)

func _bake_nav() -> void:
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nm.geometry_source_group_name = &"nav"
	nm.cell_size = 0.3
	nm.cell_height = 0.2
	nm.agent_radius = 0.6
	nm.agent_height = 1.8
	nm.agent_max_climb = 0.4
	nm.agent_max_slope = 40.0
	nm.filter_baking_aabb = AABB(Vector3(-60, -5, -75), Vector3(120, 20, 180))
	nav.navigation_mesh = nm
	if multiplayer.is_server():
		nav.bake_navigation_mesh(true)
