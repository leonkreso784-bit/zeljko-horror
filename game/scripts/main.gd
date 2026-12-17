extends Node
## Glavni izbornik.

var ip_edit: LineEdit
var status: Label
var title: Label
var t := 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ui)

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.0, 0.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(bg)

	var face_tex: Texture2D = Faces.get_face("zeljko")
	var face := TextureRect.new()
	face.texture = face_tex
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.modulate = Color(0.5, 0.15, 0.15, 0.10)
	face.name = "Face"
	ui.add_child(face)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-220, -250)
	box.custom_minimum_size = Vector2(440, 0)
	box.add_theme_constant_override("separation", 12)
	ui.add_child(box)

	title = Label.new()
	title.text = "ŽELJKO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Color(0.75, 0.05, 0.05))
	box.add_child(title)

	var sub := Label.new()
	sub.text = "Oteo je Damira. Idete po njega."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	box.add_child(sub)
	box.add_child(_spacer(20))

	var web := OS.has_feature("web")
	var online_btn := _button("IGRAJ ONLINE")
	online_btn.custom_minimum_size = Vector2(160, 58)
	online_btn.add_theme_font_size_override("font_size", 22)
	online_btn.pressed.connect(func(): Net.join_online())
	box.add_child(online_btn)
	var online_info := Label.new()
	online_info.text = "Svi koji kliknu IGRAJ ONLINE su u istoj igri (do %d igrača)." % Net.MAX_PLAYERS
	online_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	online_info.add_theme_font_size_override("font_size", 13)
	online_info.add_theme_color_override("font_color", Color(0.55, 0.55, 0.55))
	box.add_child(online_info)
	box.add_child(_spacer(10))

	var host_btn := _button("HOSTAJ LOKALNO (LAN / Tailscale)")
	host_btn.pressed.connect(func(): Net.host())
	host_btn.visible = not web
	box.add_child(host_btn)

	var row := HBoxContainer.new()
	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "IP hosta (npr. 100.x.x.x s Tailscalea)"
	ip_edit.text = _saved_ip()
	ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip_edit.custom_minimum_size = Vector2(0, 44)
	row.add_child(ip_edit)
	var join_btn := _button("PRIDRUŽI SE")
	join_btn.pressed.connect(_join)
	row.add_child(join_btn)
	row.visible = not web
	box.add_child(row)

	var quit_btn := _button("IZLAZ")
	quit_btn.pressed.connect(func(): get_tree().quit())
	quit_btn.visible = not web
	box.add_child(quit_btn)

	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color", Color(0.9, 0.6, 0.3))
	status.text = Net.last_error
	box.add_child(status)

	var info := Label.new()
	var ips := Net.local_ips()
	var controls := "WASD hod · SHIFT trk · CTRL čučanj · F svjetiljka · E interakcija · ESC izbornik"
	if web:
		info.text = "Klikni u igru da preuzme miš.  ·  " + controls
	else:
		info.text = "Tvoje IP adrese: %s   ·   Port: %d\n%s" % [", ".join(ips) if ips.size() else "-", Net.PORT, controls]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 13)
	info.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
	box.add_child(info)

	Net.status_changed.connect(_on_status)
	var args := OS.get_cmdline_user_args()
	if "--server" in args or OS.has_feature("dedicated_server"):
		Net.serve.call_deferred()
		return
	if "--online" in args:
		Net.join_online.call_deferred()
	elif "--host" in args:
		Net.host.call_deferred()
	elif "--join" in args:
		var i := args.find("--join")
		Net.join.call_deferred(args[i + 1] if i + 1 < args.size() else "127.0.0.1")

	var amb := AudioStreamPlayer.new()
	amb.stream = Sfx.get_stream("drone")
	amb.volume_db = -6
	add_child(amb)
	amb.play()

func _process(delta: float) -> void:
	t += delta
	var flick := 1.0 if fmod(t, 3.7) > 0.12 else 0.3
	title.modulate = Color(1, 1, 1, flick)
	var face := get_node_or_null("Control/Face")
	if face == null:
		for c in get_children():
			if c is Control:
				face = c.get_node_or_null("Face")
	if face:
		face.modulate.a = 0.08 + 0.06 * sin(t * 0.7) + (0.5 if fmod(t, 11.0) < 0.07 else 0.0)

func _on_status(txt: String) -> void:
	if is_instance_valid(status):
		status.text = txt

func _exit_tree() -> void:
	if Net.status_changed.is_connected(_on_status):
		Net.status_changed.disconnect(_on_status)

func _join() -> void:
	var f := FileAccess.open("user://last_ip.txt", FileAccess.WRITE)
	if f:
		f.store_string(ip_edit.text)
	Net.join(ip_edit.text)

func _saved_ip() -> String:
	if FileAccess.file_exists("user://last_ip.txt"):
		return FileAccess.get_file_as_string("user://last_ip.txt")
	return "127.0.0.1"

func _button(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(160, 44)
	b.focus_mode = Control.FOCUS_NONE
	return b

func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
