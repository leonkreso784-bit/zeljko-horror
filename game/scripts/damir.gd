extends CharacterBody3D
## Damir — mlađi brat. Vezan u podrumu; kad ga oslobodite, prati najbližeg igrača.

enum S { TIED, FOLLOW, SAVED }

var state := S.TIED
var move_speed := 0.0
var net_pos := Vector3.INF
var net_yaw := 0.0

var agent: NavigationAgent3D
var body: Humanoid
var world: Node
var cry: AudioStreamPlayer3D
var rope: MeshInstance3D
var chair: Node3D

func _ready() -> void:
	world = get_tree().current_scene
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = 0.25; cap.height = 1.35
	cs.shape = cap; cs.position.y = 0.68
	add_child(cs)
	body = Humanoid.new()
	body.setup("damir")
	add_child(body)
	agent = NavigationAgent3D.new()
	agent.radius = 0.3
	agent.height = 1.4
	agent.path_desired_distance = 0.5
	agent.target_desired_distance = 1.8
	add_child(agent)
	cry = AudioStreamPlayer3D.new()
	cry.stream = Sfx.get_stream("cry")
	cry.max_distance = 28
	cry.unit_size = 3
	cry.volume_db = 2
	cry.position.y = 1.0
	add_child(cry)
	# stolica i uže
	chair = Node3D.new()
	add_child(chair)
	var seat := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.5, 0.06, 0.5)
	seat.mesh = bm; seat.position = Vector3(0, 0.42, -0.05)
	seat.material_override = Humanoid.mat(Color(0.25, 0.17, 0.1))
	chair.add_child(seat)
	var back := MeshInstance3D.new()
	var bb := BoxMesh.new(); bb.size = Vector3(0.5, 0.6, 0.05)
	back.mesh = bb; back.position = Vector3(0, 0.75, -0.3)
	back.material_override = seat.material_override
	chair.add_child(back)
	for x in [-0.22, 0.22]:
		for z in [-0.27, 0.17]:
			var leg := MeshInstance3D.new()
			var lm := BoxMesh.new(); lm.size = Vector3(0.04, 0.42, 0.04)
			leg.mesh = lm; leg.position = Vector3(x, 0.21, z)
			leg.material_override = seat.material_override
			chair.add_child(leg)
	rope = MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.2; tm.outer_radius = 0.24
	rope.mesh = tm
	rope.position = Vector3(0, 0.75, -0.05)
	rope.material_override = Humanoid.mat(Color(0.6, 0.5, 0.3))
	chair.add_child(rope)
	_apply_state()

func _apply_state() -> void:
	body.pose = "tied" if state == S.TIED else "stand"
	chair.visible = state == S.TIED
	if state == S.TIED:
		if not cry.playing:
			cry.play()
	else:
		cry.stop()

func _physics_process(delta: float) -> void:
	body.pose = "tied" if state == S.TIED else "stand"
	chair.visible = state == S.TIED
	if state == S.TIED and not cry.playing and world.act >= 2:
		cry.play()
	elif state != S.TIED and cry.playing:
		cry.stop()
	body.animate(move_speed, delta)
	if not multiplayer.is_server():
		if net_pos != Vector3.INF:
			global_position = global_position.lerp(net_pos, clampf(delta * 12.0, 0.0, 1.0)) if global_position.distance_to(net_pos) < 6.0 else net_pos
			rotation.y = lerp_angle(rotation.y, net_yaw, delta * 12.0)
		return
	if state != S.FOLLOW:
		return
	var leader: Node3D = null
	var bd := INF
	for p in get_tree().get_nodes_in_group("players"):
		if p.downed:
			continue
		var d := global_position.distance_to(p.global_position)
		if d < bd:
			bd = d; leader = p
	if leader == null:
		move_speed = 0.0
		return
	agent.target_position = leader.global_position
	var to := agent.get_next_path_position() - global_position
	to.y = 0
	var spd := 0.0
	if bd > 2.2:
		spd = clampf(bd * 1.2, 2.5, 6.2)
	if bd > 25.0:
		# zaostao predaleko — teleportira se iza vođe (da ne zapne)
		global_position = leader.global_position - leader.global_transform.basis.z * -1.5
	if to.length() > 0.05 and spd > 0.0:
		var dir := to.normalized()
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 8.0)
	else:
		velocity.x = 0; velocity.z = 0
	velocity.y = -0.5 if is_on_floor() else velocity.y - 18.0 * delta
	move_and_slide()
	move_speed = Vector2(velocity.x, velocity.z).length()
