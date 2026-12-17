extends Node
## Proceduralno generirani zvukovi (bez vanjskih fileova, bez licenci).
## Ako postoji pravi zvuk u res://assets/audio/<ime>.ogg ili .wav, koristi se on.

const RATE := 22050
var streams := {}

func _ready() -> void:
	streams["screech"] = _screech()
	streams["stinger"] = _stinger()
	streams["boom"] = _boom()
	streams["step"] = _step(0.6)
	streams["heavy_step"] = _step(1.0, 70.0)
	streams["slam"] = _slam()
	streams["creak"] = _creak()
	streams["heartbeat"] = _heartbeat()
	streams["whisper"] = _whisper()
	streams["drone"] = _drone()
	streams["wind"] = _wind()
	streams["cry"] = _cry()
	streams["pickup"] = _pickup()
	streams["locked"] = _locked()
	streams["click"] = _click()
	streams["knock"] = _knock()
	for n in streams.keys():
		for ext in ["ogg", "wav", "mp3"]:
			var p := "res://assets/audio/%s.%s" % [n, ext]
			if ResourceLoader.exists(p):
				streams[n] = load(p)
				break

func get_stream(n: String) -> AudioStream:
	return streams.get(n)

## Jednokratni 2D zvuk.
func play(n: String, vol_db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = streams.get(n)
	p.volume_db = vol_db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

## Jednokratni 3D zvuk na poziciji.
func play_at(n: String, pos: Vector3, vol_db := 0.0, pitch := 1.0, max_dist := 40.0) -> void:
	var tree := get_tree()
	if tree.current_scene == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = streams.get(n)
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.max_distance = max_dist
	p.unit_size = 4.0
	tree.current_scene.add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)

# ---------- generatori ----------

func _make(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w

func _buf(sec: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(sec * RATE))
	return a

func _saw(ph: float) -> float:
	return 2.0 * (ph - floor(ph + 0.5))

func _screech() -> AudioStreamWAV:
	var a := _buf(1.5)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var ph := [0.0, 0.0, 0.0, 0.0, 0.0]
	var det := [1.0, 1.06, 1.49, 0.71, 2.13]
	var lp := 0.0
	for i in a.size():
		var t := float(i) / RATE
		var env := minf(t * 40.0, 1.0) * pow(maxf(1.0 - t / 1.5, 0.0), 1.2)
		var f := 900.0 - 500.0 * t + 120.0 * sin(t * 37.0)
		var s := 0.0
		for k in 5:
			ph[k] += f * det[k] / RATE
			s += _saw(ph[k])
		var n := rng.randf_range(-1, 1)
		lp += (n - lp) * 0.35
		a[i] = (s * 0.22 + lp * 0.8) * env * 1.4
	return _make(a)

func _stinger() -> AudioStreamWAV:
	var a := _buf(3.0)
	var freqs := [55.0, 58.3, 82.4, 466.2, 493.9, 523.3, 739.9]
	for i in a.size():
		var t := float(i) / RATE
		var env := minf(t * 30.0, 1.0) * exp(-t * 1.1)
		var s := 0.0
		for k in freqs.size():
			var f: float = freqs[k] * (1.0 + 0.004 * sin(t * (3.0 + k)))
			s += sin(TAU * f * t) * (1.6 if k < 3 else 0.5)
		a[i] = tanh(s * 0.35) * env
	return _make(a)

func _boom() -> AudioStreamWAV:
	var a := _buf(2.5)
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	var lp := 0.0
	for i in a.size():
		var t := float(i) / RATE
		var f := 45.0 + 60.0 * exp(-t * 8.0)
		lp += (rng.randf_range(-1, 1) - lp) * 0.02
		a[i] = tanh((sin(TAU * f * t) * 1.5 + lp * 3.0) * exp(-t * 1.6))
	return _make(a)

func _step(vol: float, base := 0.0) -> AudioStreamWAV:
	var a := _buf(0.18)
	var rng := RandomNumberGenerator.new(); rng.seed = int(vol * 100 + base)
	var lp := 0.0
	for i in a.size():
		var t := float(i) / RATE
		lp += (rng.randf_range(-1, 1) - lp) * 0.25
		var s := lp * 1.6
		if base > 0.0:
			s += sin(TAU * base * t) * 0.9
		a[i] = s * exp(-t * 30.0) * vol
	return _make(a)

func _slam() -> AudioStreamWAV:
	var a := _buf(1.2)
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	var lp := 0.0
	for i in a.size():
		var t := float(i) / RATE
		lp += (rng.randf_range(-1, 1) - lp) * 0.3
		var s := sin(TAU * 60.0 * t) * exp(-t * 6.0) * 1.5 + lp * exp(-t * 18.0) * 2.0
		s += sin(TAU * 180.0 * t) * exp(-t * 9.0) * 0.4
		a[i] = tanh(s)
	return _make(a)

func _creak() -> AudioStreamWAV:
	var a := _buf(1.1)
	var ph := 0.0
	for i in a.size():
		var t := float(i) / RATE
		var f := 140.0 + 90.0 * sin(t * 4.0) + 30.0 * sin(t * 23.0)
		ph += f / RATE
		var pulse := 1.0 if fmod(ph, 1.0) < 0.12 else 0.0
		var env := sin(PI * t / 1.1)
		a[i] = (pulse - 0.12) * env * 0.9
	return _make(a)

func _heartbeat() -> AudioStreamWAV:
	var a := _buf(0.9)
	for i in a.size():
		var t := float(i) / RATE
		var s := 0.0
		for st in [0.0, 0.28]:
			var u: float = t - st
			if u >= 0.0:
				s += sin(TAU * 52.0 * u) * exp(-u * 22.0) * (1.0 if st == 0.0 else 0.7)
		a[i] = tanh(s * 2.0)
	return _make(a)

func _whisper() -> AudioStreamWAV:
	var a := _buf(2.2)
	var rng := RandomNumberGenerator.new(); rng.seed = 21
	var hp := 0.0; var prev := 0.0
	for i in a.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1, 1)
		hp = 0.9 * (hp + n - prev); prev = n
		var syll := pow(maxf(sin(t * 11.0 + sin(t * 3.0) * 2.0), 0.0), 3.0)
		a[i] = hp * syll * sin(PI * t / 2.2) * 0.45
	return _make(a)

func _drone() -> AudioStreamWAV:
	var sec := 8.0
	var a := _buf(sec)
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var lp := 0.0
	for i in a.size():
		var t := float(i) / RATE
		lp += (rng.randf_range(-1, 1) - lp) * 0.01
		var s := sin(TAU * 41.0 * t) * 0.5 + sin(TAU * 41.25 * t) * 0.4 + sin(TAU * 61.75 * t) * 0.2
		s *= 0.7 + 0.3 * sin(TAU * t / sec)
		a[i] = (s * 0.5 + lp * 2.5) * 0.6
	return _make(a, true)

func _wind() -> AudioStreamWAV:
	var sec := 10.0
	var a := _buf(sec)
	var rng := RandomNumberGenerator.new(); rng.seed = 9
	var lp := 0.0; var lp2 := 0.0
	for i in a.size():
		var t := float(i) / RATE
		var cut := 0.02 + 0.03 * (0.5 + 0.5 * sin(TAU * t / sec * 2.0))
		lp += (rng.randf_range(-1, 1) - lp) * cut
		lp2 += (lp - lp2) * cut
		a[i] = lp2 * 6.0 * (0.6 + 0.4 * sin(TAU * t / sec))
	return _make(a, true)

func _cry() -> AudioStreamWAV:
	var a := _buf(3.0)
	var ph := 0.0
	var rng := RandomNumberGenerator.new(); rng.seed = 33
	for i in a.size():
		var t := float(i) / RATE
		var seg := fmod(t, 0.75)
		var f := 420.0 - seg * 180.0 + 12.0 * sin(t * 38.0)
		ph += f / RATE
		var env := sin(PI * clampf(seg / 0.6, 0.0, 1.0)) * (1.0 if seg < 0.6 else 0.0)
		var s := sin(TAU * ph) * 0.6 + sin(TAU * ph * 2.0) * 0.25 + sin(TAU * ph * 3.0) * 0.1
		s += rng.randf_range(-1, 1) * 0.15
		a[i] = s * env * 0.35
	return _make(a)

func _pickup() -> AudioStreamWAV:
	var a := _buf(0.35)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = (sin(TAU * 660.0 * t) * 0.4 + sin(TAU * 990.0 * t) * 0.2) * exp(-t * 9.0)
	return _make(a)

func _locked() -> AudioStreamWAV:
	var a := _buf(0.4)
	var rng := RandomNumberGenerator.new(); rng.seed = 4
	for i in a.size():
		var t := float(i) / RATE
		var s := 0.0
		for st in [0.0, 0.12, 0.22]:
			var u: float = t - st
			if u >= 0.0:
				s += (rng.randf_range(-1, 1) * 0.6 + sin(TAU * 900.0 * u) * 0.4) * exp(-u * 60.0)
		a[i] = s
	return _make(a)

func _click() -> AudioStreamWAV:
	var a := _buf(0.06)
	for i in a.size():
		var t := float(i) / RATE
		a[i] = sin(TAU * 2200.0 * t) * exp(-t * 120.0) * 0.6
	return _make(a)

func _knock() -> AudioStreamWAV:
	var a := _buf(1.4)
	for i in a.size():
		var t := float(i) / RATE
		var s := 0.0
		for st in [0.0, 0.35, 0.7]:
			var u: float = t - st
			if u >= 0.0:
				s += sin(TAU * 110.0 * u) * exp(-u * 35.0) + sin(TAU * 230.0 * u) * exp(-u * 50.0) * 0.5
		a[i] = tanh(s * 1.5)
	return _make(a)
