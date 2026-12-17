extends CharacterBody3D
## Igrač (first-person). Autoritet nad kretanjem ima vlasnik (peer id = ime noda).
## Server odlučuje o tome je li igrač pao (uhvatio ga Željko) i o podizanju.

const WALK := 3.3
const RUN := 6.0
const CROUCH := 1.7
const ACCEL := 10.0
const GRAVITY := 18.0
const MOUSE_SENS := 0.0022

var pitch := 0.0
var light_on := true
var move_speed := 0.0
var sprinting := false
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var has_net := false

var downed := false
var crouching := false
var stamina := 1.0
var battery := 1.0
var exhausted := false
var cam: Camera3D
var head: Node3D
var flash: SpotLight3D
var body: Humanoid
var step_t := 0.0
var bob_t := 0.0
var step_player: AudioStreamPlayer3D
var ray: RayCast3D
var hold_t := 0.0
var hold_target: Node = null
var flicker := 0.0      # world postavlja kad je Željko blizu
var shake := 0.0
var world: Node

func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())

func is_local() -> bool:
	return is_multiplayer_authority()

func _ready() -> void:
	world = get_tree().current_scene
	add_to_group("players")
	head = Node3D.new()
	head.position.y = 1.62
	add_child(head)

	body = Humanoid.new()
	body.setup("player")
	add_child(body)

	flash = SpotLight3D.new()
	flash.light_color = Color(1.0, 0.93, 0.8)
	flash.light_energy = 6.0
	flash.spot_range = 30.0
	flash.spot_angle = 27.0
	flash.spot_angle_attenuation = 0.6
	flash.spot_attenuation = 0.8
	flash.shadow_enabled = true
	flash.light_volumetric_fog_energy = 1.4
	flash.position = Vector3(0.18, -0.15, -0.1)
	head.add_child(flash)

	step_player = AudioStreamPlayer3D.new()
	step_player.max_distance = 30
	step_player.position.y = 0.1
	add_child(step_player)

	if is_local():
		# početna pozicija (host lijevo, gost desno od kombija)
		var slot := 0 if multiplayer.is_server() else 1 + (name.to_int() % 3)
		global_position = Vector3(1.5 + slot * 1.4, 0.3, 91.0)
		cam = Camera3D.new()
		cam.fov = 75
		cam.near = 0.05
		cam.far = 400
		cam.current = true
		head.add_child(cam)
		# vlastito tijelo se ne vidi u kameri, ali baca sjenu
		for mi in body.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).layers = 2
		cam.cull_mask = 0xFFFFF & ~2
		ray = RayCast3D.new()
		ray.target_position = Vector3(0, 0, -2.6)
		ray.collide_with_areas = true
		ray.collision_mask = 1 | 4 | 16
		ray.add_exception(self)
		cam.add_child(ray)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if not is_local():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENS)
		pitch = clampf(pitch - event.relative.y * MOUSE_SENS, -1.45, 1.45)
	elif event.is_action_pressed("flashlight") and not downed:
		if battery > 0.0:
			light_on = not light_on
			Sfx.play("click", -8)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if world and not world.menu_open():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	head.rotation.x = pitch
	if is_local():
		_local_move(delta)
	elif has_net:
		var d := global_position.distance_to(net_pos)
		global_position = net_pos if d > 8.0 else global_position.lerp(net_pos, clampf(delta * 14.0, 0.0, 1.0))
		rotation.y = lerp_angle(rotation.y, net_yaw, delta * 14.0)
	_footsteps(delta)
	body.pose = "down" if downed else "stand"
	body.animate(move_speed, delta)
	_update_light(delta)

func _local_move(delta: float) -> void:
	var input := Vector2.ZERO
	var can_control := not downed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if can_control:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	crouching = can_control and Input.is_action_pressed("crouch")
	var want_run := can_control and Input.is_action_pressed("sprint") and input.y < 0 and not crouching and not exhausted
	var speed := CROUCH if crouching else (RUN if want_run else WALK)
	if want_run and input.length() > 0.1:
		stamina = maxf(stamina - delta / 6.0, 0.0)
		if stamina <= 0.0:
			exhausted = true
	else:
		stamina = minf(stamina + delta / 9.0, 1.0)
		if stamina > 0.35:
			exhausted = false
	sprinting = want_run and input.length() > 0.1
	var dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	var target := dir * speed
	velocity.x = lerpf(velocity.x, target.x, ACCEL * delta)
	velocity.z = lerpf(velocity.z, target.z, ACCEL * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5
	if downed:
		velocity.x = 0; velocity.z = 0
	move_and_slide()
	move_speed = Vector2(velocity.x, velocity.z).length()

	# kamera: čučanj, bob, pad, potres
	var h := 1.62
	if crouching: h = 1.05
	if downed: h = 0.35
	head.position.y = lerpf(head.position.y, h, delta * 8.0)
	bob_t += delta * move_speed * 1.9
	var bob := sin(bob_t) * 0.035 * clampf(move_speed / 4.0, 0.0, 1.5)
	shake = maxf(shake - delta * 2.0, 0.0)
	cam.position = Vector3(cos(bob_t * 0.5) * 0.02 * clampf(move_speed / 4.0, 0, 1), bob, 0)
	cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.06
	cam.rotation.z = lerpf(cam.rotation.z, (0.5 if downed else 0.0), delta * 3.0)
	cam.fov = lerpf(cam.fov, 82.0 if sprinting else 75.0, delta * 4.0)

	# baterija
	if light_on:
		battery = maxf(battery - delta / 420.0, 0.0)
		if battery <= 0.0:
			light_on = false
	_interaction(delta, can_control)

func _interaction(delta: float, can_control: bool) -> void:
	var target: Node = null
	if can_control and ray.is_colliding():
		target = world.find_interactable(ray.get_collider())
	# podizanje palog prijatelja
	if can_control and target == null:
		for p in get_tree().get_nodes_in_group("players"):
			if p != self and p.downed and p.global_position.distance_to(global_position) < 2.2:
				target = p
				break
	var prompt := ""
	var hold_needed := 0.0
	if target:
		if target.is_in_group("players"):
			prompt = "[E] Drži za podići prijatelja"
			hold_needed = 2.5
		else:
			prompt = world.interact_prompt(target)
			hold_needed = world.interact_hold(target)
	if target and Input.is_action_pressed("interact") and prompt != "":
		if hold_target != target:
			hold_t = 0.0
			hold_target = target
		hold_t += delta
		if hold_t >= hold_needed:
			if target.is_in_group("players"):
				world.request_revive.rpc_id(1, target.name.to_int())
			else:
				world.request_interact.rpc_id(1, target.get_meta("iid"))
			hold_t = -999.0   # ne ponavljaj dok se ne pusti
	else:
		hold_t = 0.0
		hold_target = null
	world.hud_prompt(prompt, clampf(hold_t / maxf(hold_needed, 0.01), 0.0, 1.0) if hold_needed > 0.05 and hold_t > 0 else 0.0)

func _footsteps(delta: float) -> void:
	if move_speed < 0.6 or downed:
		step_t = 0.0
		return
	step_t += delta * move_speed
	if step_t > 1.9:
		step_t = 0.0
		var vol := -14.0 if crouching else (-2.0 if sprinting else -8.0)
		step_player.stream = Sfx.get_stream("step")
		step_player.volume_db = vol
		step_player.pitch_scale = randf_range(0.8, 1.15)
		step_player.play()

func _update_light(delta: float) -> void:
	var on := light_on and not downed
	var e := 6.0
	if is_local():
		if battery < 0.15:
			e *= 0.4 + 0.6 * float(randf() > 0.15)
		if flicker > 0.0:
			e *= float(randf() > flicker * 0.6) * randf_range(0.3, 1.0)
	flash.visible = on
	flash.light_energy = lerpf(flash.light_energy, e, delta * 20.0)

## Poziva world.player_downed (samo server odlučuje).
func set_downed(v: bool) -> void:
	downed = v
	if v:
		velocity = Vector3.ZERO
	if is_local():
		world.on_local_downed(v)

func add_battery(amount: float) -> void:
	battery = minf(battery + amount, 1.0)
