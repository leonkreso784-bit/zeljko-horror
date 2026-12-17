class_name Humanoid
extends Node3D
## Proceduralni 3D lik s animacijom hoda/trčanja. Lice = tekstura (fotografija) na glavi.
## Kad Željko/Damir dobiju pravi 3D model (res://assets/characters/<ime>.glb),
## koristi se taj model umjesto ovog.

var kind := "player"
var height := 1.8
var phase := 0.0
var pose := "stand"   # stand | tied | down | lunge
var hip_l: Node3D
var hip_r: Node3D
var sh_l: Node3D
var sh_r: Node3D
var neck: Node3D
var torso: Node3D
var custom_model: Node3D = null
var anim: AnimationPlayer = null

const FACE_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_always;
uniform sampler2D face : source_color, filter_linear_mipmap;
uniform float darkness = 1.0;
void fragment() {
	vec2 d = (UV - 0.5) * vec2(2.0, 1.75);
	float m = 1.0 - smoothstep(0.78, 1.0, length(d));
	vec4 c = texture(face, UV);
	ALBEDO = c.rgb * darkness;
	ROUGHNESS = 0.8;
	ALPHA = m * c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
"""

static func mat(col: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m

func setup(p_kind: String) -> void:
	kind = p_kind
	var glb := "res://assets/characters/%s.glb" % kind
	if ResourceLoader.exists(glb):
		custom_model = load(glb).instantiate()
		add_child(custom_model)
		anim = custom_model.find_child("AnimationPlayer", true, false)
		return
	match kind:
		"zeljko":
			height = 2.08
			_build(Color(0.16, 0.15, 0.13), Color(0.09, 0.08, 0.08), Color(0.55, 0.47, 0.42), 1.15, true)
		"damir":
			height = 1.4
			_build(Color(0.55, 0.12, 0.1), Color(0.15, 0.17, 0.25), Color(0.86, 0.7, 0.6), 0.9, false)
		_:
			height = 1.8
			_build(Color(0.18, 0.22, 0.17), Color(0.12, 0.12, 0.14), Color(0.8, 0.65, 0.55), 1.0, false)

func _limb(parent: Node3D, length: float, radius: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = length + radius
	cm.radial_segments = 10
	cm.rings = 4
	mi.mesh = cm
	mi.material_override = m
	mi.position.y = -length * 0.5
	parent.add_child(mi)
	return mi

func _build(shirt: Color, pants: Color, skin: Color, arm_scale: float, apron: bool) -> void:
	var s := height / 1.8
	var m_shirt := mat(shirt)
	var m_pants := mat(pants)
	var m_skin := mat(skin, 0.7)
	var leg_len := 0.86 * s
	var torso_len := 0.62 * s

	# noge
	hip_l = Node3D.new(); hip_l.position = Vector3(-0.11 * s, leg_len, 0); add_child(hip_l)
	hip_r = Node3D.new(); hip_r.position = Vector3(0.11 * s, leg_len, 0); add_child(hip_r)
	_limb(hip_l, leg_len, 0.075 * s, m_pants)
	_limb(hip_r, leg_len, 0.075 * s, m_pants)
	for h in [hip_l, hip_r]:
		var boot := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.13, 0.08, 0.26) * s
		boot.mesh = bm; boot.material_override = mat(Color(0.05, 0.04, 0.03))
		boot.position = Vector3(0, -leg_len + 0.03, 0.05 * s)
		h.add_child(boot)

	# trup
	torso = Node3D.new(); torso.position.y = leg_len; add_child(torso)
	var tm := MeshInstance3D.new()
	var cap := CapsuleMesh.new(); cap.radius = 0.2 * s; cap.height = torso_len + 0.2 * s
	tm.mesh = cap; tm.material_override = m_shirt
	tm.scale = Vector3(1.05, 1.0, 0.68)
	tm.position.y = torso_len * 0.5
	torso.add_child(tm)
	if apron:
		var ap := MeshInstance3D.new()
		var am := BoxMesh.new(); am.size = Vector3(0.36, 0.85, 0.02) * s
		ap.mesh = am
		var apm := mat(Color(0.32, 0.27, 0.2))
		ap.material_override = apm
		ap.position = Vector3(0, torso_len * 0.35, 0.15 * s)
		torso.add_child(ap)
		# mrlje
		for i in 5:
			var st := MeshInstance3D.new()
			var sm := SphereMesh.new(); sm.radius = 0.05 + 0.03 * (i % 3); sm.height = sm.radius * 0.3
			st.mesh = sm; st.material_override = mat(Color(0.22, 0.02, 0.01), 0.4)
			st.rotation.x = PI / 2
			st.position = Vector3(-0.12 + 0.06 * i, torso_len * 0.1 + 0.08 * (i % 2) * 3.0, 0.165 * s)
			torso.add_child(st)

	# ruke
	var arm_len := 0.62 * s * arm_scale
	sh_l = Node3D.new(); sh_l.position = Vector3(-0.27 * s, torso_len, 0); torso.add_child(sh_l)
	sh_r = Node3D.new(); sh_r.position = Vector3(0.27 * s, torso_len, 0); torso.add_child(sh_r)
	_limb(sh_l, arm_len, 0.06 * s, m_shirt)
	_limb(sh_r, arm_len, 0.06 * s, m_shirt)
	for sh in [sh_l, sh_r]:
		var hand := MeshInstance3D.new()
		var hm := SphereMesh.new(); hm.radius = 0.06 * s; hm.height = 0.14 * s
		hand.mesh = hm; hand.material_override = m_skin
		hand.position.y = -arm_len - 0.03
		sh.add_child(hand)

	if kind == "zeljko":
		var axe_path := "res://assets/polyhaven/models/hatchet/hatchet.gltf"
		if ResourceLoader.exists(axe_path):
			var axe: Node3D = load(axe_path).instantiate()
			axe.position = Vector3(0, -arm_len - 0.05, 0.05)
			axe.rotation = Vector3(PI / 2, 0, PI)
			axe.scale = Vector3.ONE * 1.3
			sh_r.add_child(axe)

	# vrat + glava
	neck = Node3D.new(); neck.position.y = torso_len + 0.08 * s; torso.add_child(neck)
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new(); sph.radius = 0.13 * s; sph.height = 0.3 * s
	head.mesh = sph; head.material_override = m_skin
	head.position.y = 0.15 * s
	neck.add_child(head)
	var hair := MeshInstance3D.new()
	var hsph := SphereMesh.new(); hsph.radius = 0.135 * s; hsph.height = 0.2 * s
	hair.mesh = hsph; hair.material_override = mat(Color(0.07, 0.05, 0.04) if kind != "damir" else Color(0.25, 0.16, 0.08))
	hair.position = Vector3(0, 0.2 * s, -0.02 * s)
	neck.add_child(hair)

	if kind == "zeljko" or kind == "damir":
		var fq := MeshInstance3D.new()
		var q := QuadMesh.new(); q.size = Vector2(0.27, 0.31) * s
		fq.mesh = q
		var sm := ShaderMaterial.new()
		var sh := Shader.new(); sh.code = FACE_SHADER
		sm.shader = sh
		sm.set_shader_parameter("face", Faces.get_face(kind))
		fq.material_override = sm
		fq.position = Vector3(0, 0.15 * s, 0.118 * s)
		neck.add_child(fq)
		if kind == "zeljko":
			neck.rotation.z = 0.18   # nakrivljena glava
			torso.rotation.x = 0.12  # pogrbljen
	for c in find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func animate(speed: float, delta: float) -> void:
	if custom_model:
		if anim:
			var want := "Idle"
			if pose == "tied":
				want = "Sit"
			elif speed > 4.0:
				want = "Run"
			elif speed > 0.3:
				want = "Walk"
			for n in [want, want.to_lower()]:
				if anim.has_animation(n) and anim.current_animation != n:
					anim.play(n, 0.2)
		return
	if hip_l == null:
		return
	match pose:
		"tied":
			hip_l.rotation.x = -PI / 2; hip_r.rotation.x = -PI / 2
			torso.position.y = height * 0.28
			hip_l.position.y = height * 0.28; hip_r.position.y = height * 0.28
			sh_l.rotation = Vector3(0.5, 0, 0.25); sh_r.rotation = Vector3(0.5, 0, -0.25)
			phase += delta * 9.0
			torso.rotation.x = 0.25 + sin(phase) * 0.03   # jeca
			neck.rotation.x = 0.45
			rotation.z = 0.0
			return
		"down":
			rotation.x = lerp_angle(rotation.x, -PI / 2.2, delta * 6.0)
			position.y = lerpf(position.y, 0.25, delta * 6.0)
			return
	rotation.x = lerp_angle(rotation.x, 0.0, delta * 8.0)
	position.y = lerpf(position.y, 0.0, delta * 8.0)
	var leg := height * 0.478
	torso.position.y = leg
	hip_l.position.y = leg; hip_r.position.y = leg
	var amp := clampf(speed / 5.0, 0.0, 1.0) * 0.75
	phase += delta * (2.0 + speed * 1.9)
	var sw := sin(phase) * amp
	hip_l.rotation.x = sw
	hip_r.rotation.x = -sw
	if pose == "lunge":
		sh_l.rotation.x = lerpf(sh_l.rotation.x, -1.5, delta * 10.0)
		sh_r.rotation.x = lerpf(sh_r.rotation.x, -2.4, delta * 10.0)
	else:
		sh_l.rotation.x = -sw * 0.9
		sh_r.rotation.x = sw * 0.9
		sh_l.rotation.z = 0.08; sh_r.rotation.z = -0.08
	torso.position.y = leg + absf(cos(phase)) * amp * 0.05
	if kind != "zeljko":
		torso.rotation.x = amp * 0.15
		neck.rotation.x = 0.0
