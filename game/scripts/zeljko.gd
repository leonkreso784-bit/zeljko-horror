extends CharacterBody3D
## Željko — AI progonitelj. Sve odluke donosi server; klijenti samo primaju poziciju i stanje.

enum S { PATROL, INVESTIGATE, CHASE, SEARCH, RETREAT, WAIT }

var state := S.WAIT
var move_speed := 0.0
var net_pos := Vector3.INF
var net_yaw := 0.0

var agent: NavigationAgent3D
var body: Humanoid
var world: Node
var target_player: Node3D = null
var last_seen := Vector3.ZERO
var timer := 0.0
var patrol_target := Vector3.ZERO
var step_t := 0.0
var steps: AudioStreamPlayer3D
var voice: AudioStreamPlayer3D
var voice_t := 6.0
var stuck_t := 0.0
var last_pos := Vector3.ZERO
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	world = get_tree().current_scene
	rng.seed = 99
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = 0.35; cap.height = 2.0
	cs.shape = cap; cs.position.y = 1.0
	add_child(cs)
	body = Humanoid.new()
	body.setup("zeljko")
	add_child(body)
	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 0.6
	agent.target_desired_distance = 0.8
	agent.radius = 0.4
	agent.height = 2.0
	agent.max_speed = 6.0
	add_child(agent)
	steps = AudioStreamPlayer3D.new()
	steps.max_distance = 35; steps.unit_size = 5
	add_child(steps)
	voice = AudioStreamPlayer3D.new()
	voice.max_distance = 25; voice.unit_size = 3
	voice.position.y = 1.8
	add_child(voice)
	# crvenkasti sjaj očiju u mraku
	var eye := OmniLight3D.new()
	eye.light_color = Color(1, 0.1, 0.05)
	eye.light_energy = 0.04
	eye.omni_range = 1.2
	eye.position = Vector3(0, 1.95, 0.35)
	add_child(eye)
	last_pos = global_position

func _physics_process(delta: float) -> void:
	body.pose = "lunge" if state == S.CHASE and target_player and target_player.global_position.distance_to(global_position) < 3.5 else "stand"
	body.animate(move_speed, delta)
	_sounds(delta)
	if not multiplayer.is_server():
		if net_pos != Vector3.INF:
			global_position = global_position.lerp(net_pos, clampf(delta * 12.0, 0.0, 1.0)) if global_position.distance_to(net_pos) < 6.0 else net_pos
			rotation.y = lerp_angle(rotation.y, net_yaw, delta * 12.0)
		return
	_think(delta)

func _speed() -> float:
	var act: int = world.act
	match state:
		S.PATROL: return 1.7 if act < 3 else 2.4
		S.INVESTIGATE: return 2.6
		S.SEARCH: return 2.2
		S.RETREAT: return 1.6
		S.CHASE: return 4.5 if act < 3 else 5.1
	return 0.0

func _think(delta: float) -> void:
	timer -= delta
	var seen := _look()
	if state != S.RETREAT and state != S.WAIT:
		if seen:
			if state != S.CHASE:
				world._bcast("on_chase_start", [seen.name.to_int()])
			state = S.CHASE
			target_player = seen
			last_seen = seen.global_position
			timer = 5.0
		elif world.act >= 3:
			# bijeg: Željko uvijek zna gdje ste
			var n := _nearest_player()
			if n and state != S.CHASE:
				state = S.INVESTIGATE
				last_seen = n.global_position
		else:
			var heard := _listen()
			if heard != Vector3.INF and state != S.CHASE:
				state = S.INVESTIGATE
				last_seen = heard
				timer = 8.0

	match state:
		S.WAIT:
			move_speed = 0.0
			velocity = Vector3.ZERO
			if world.act >= 1:
				state = S.PATROL
				_pick_patrol()
			return
		S.PATROL:
			if agent.is_navigation_finished() or timer <= 0.0:
				_pick_patrol()
		S.INVESTIGATE:
			agent.target_position = last_seen
			if agent.is_navigation_finished() or timer <= 0.0:
				state = S.SEARCH
				timer = 6.0
		S.CHASE:
			if target_player == null or not is_instance_valid(target_player) or target_player.downed:
				state = S.SEARCH
				timer = 4.0
			else:
				agent.target_position = target_player.global_position if seen else last_seen
				if not seen and (agent.is_navigation_finished() or timer <= 0.0):
					state = S.SEARCH
					timer = 7.0
					world._bcast("on_chase_end")
				var d := global_position.distance_to(target_player.global_position)
				if d < 1.35 and absf(global_position.y - target_player.global_position.y) < 1.5:
					_catch(target_player)
		S.SEARCH:
			if agent.is_navigation_finished():
				agent.target_position = last_seen + Vector3(rng.randf_range(-7, 7), 0, rng.randf_range(-7, 7))
			if timer <= 0.0:
				state = S.PATROL
				_pick_patrol()
		S.RETREAT:
			if timer <= 0.0:
				state = S.PATROL
				_pick_patrol()

	_open_doors()
	var next := agent.get_next_path_position()
	var to := next - global_position
	to.y = 0
	var spd := _speed()
	if to.length() > 0.05 and not agent.is_navigation_finished():
		var dir := to.normalized()
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
		var look_yaw := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, look_yaw, delta * 8.0)
	else:
		velocity.x = move_toward(velocity.x, 0, delta * 10)
		velocity.z = move_toward(velocity.z, 0, delta * 10)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = -0.5
	move_and_slide()
	move_speed = Vector2(velocity.x, velocity.z).length()
	# zapeo? izaberi drugi cilj
	stuck_t += delta
	if stuck_t > 2.5:
		if global_position.distance_to(last_pos) < 0.5 and spd > 0.1 and state != S.CHASE:
			_pick_patrol()
		stuck_t = 0.0
		last_pos = global_position

func _pick_patrol() -> void:
	var pts: Array = world.patrol_points()
	if pts.is_empty():
		return
	patrol_target = pts[rng.randi() % pts.size()]
	agent.target_position = patrol_target
	timer = 25.0

func _nearest_player() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed:
			continue
		var d := global_position.distance_to(p.global_position)
		if d < bd:
			bd = d; best = p
	return best

func _look() -> Node3D:
	var eye := global_position + Vector3(0, 1.85, 0)
	var fwd := global_transform.basis.z
	var space := get_world_3d().direct_space_state
	var best: Node3D = null
	var best_d := INF
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed:
			continue
		var tgt: Vector3 = p.global_position + Vector3(0, 1.3 if not p.crouching else 0.8, 0)
		var to := tgt - eye
		var d := to.length()
		var rng_view: float = 16.0 + 6.0 * world.act
		if p.light_on:
			rng_view += 10.0
		if p.crouching:
			rng_view *= 0.6
		if d > rng_view:
			continue
		var close := d < 3.0
		if not close and fwd.dot(to.normalized()) < cos(deg_to_rad(65)):
			continue
		var q := PhysicsRayQueryParameters3D.create(eye, tgt, 1 | 4)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty() and d < best_d:
			best = p; best_d = d
	return best

func _listen() -> Vector3:
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed:
			continue
		var d := global_position.distance_to(p.global_position)
		if p.sprinting and d < 20.0:
			return p.global_position
		if p.move_speed > 2.0 and not p.crouching and d < 7.0:
			return p.global_position
	var noise: Vector3 = world.consume_noise(global_position)
	return noise

func _catch(p: Node3D) -> void:
	world._bcast("player_downed", [p.name.to_int(), true])
	world._bcast("on_player_caught", [p.name.to_int()])
	state = S.RETREAT
	timer = 9.0
	target_player = null
	var away: Array = world.patrol_points()
	if not away.is_empty():
		agent.target_position = away[rng.randi() % away.size()]

func _open_doors() -> void:
	for d in world.doors_near(global_position, 1.8):
		world.npc_open_door(d)

func ambush(pos: Vector3, yaw: float) -> void:
	global_position = pos
	rotation.y = yaw
	state = S.INVESTIGATE
	timer = 3.0
	var n := _nearest_player()
	if n:
		last_seen = n.global_position

func _sounds(delta: float) -> void:
	if move_speed > 0.4:
		step_t += delta * move_speed
		if step_t > 2.2:
			step_t = 0.0
			steps.stream = Sfx.get_stream("heavy_step")
			steps.volume_db = 2.0 if state == S.CHASE else -3.0
			steps.pitch_scale = randf_range(0.7, 0.9)
			steps.play()
	voice_t -= delta
	if voice_t <= 0.0:
		voice_t = randf_range(7.0, 14.0)
		voice.stream = Sfx.get_stream("whisper")
		voice.pitch_scale = randf_range(0.55, 0.75)
		voice.volume_db = 0.0
		voice.play()
