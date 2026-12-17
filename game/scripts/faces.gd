extends Node
## Lica likova. Ako postoji fotografija u res://assets/faces/<ime>.png|jpg, koristi se ona
## (izrezano lice, sprijeda). Inače se generira privremeno lice.

var cache := {}

func get_face(who: String) -> Texture2D:
	if cache.has(who):
		return cache[who]
	var tex: Texture2D = null
	for ext in ["png", "jpg", "jpeg", "webp"]:
		var p := "res://assets/faces/%s.%s" % [who, ext]
		if ResourceLoader.exists(p):
			tex = load(p)
			break
	if tex == null:
		tex = ImageTexture.create_from_image(_zeljko_img() if who == "zeljko" else _damir_img())
	cache[who] = tex
	return tex

func _ellipse(img: Image, c: Vector2, r: Vector2, col: Color, soft := 0.0) -> void:
	for y in range(int(c.y - r.y - 2), int(c.y + r.y + 2)):
		for x in range(int(c.x - r.x - 2), int(c.x + r.x + 2)):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var d := Vector2((x - c.x) / r.x, (y - c.y) / r.y).length()
			if d <= 1.0:
				var a := 1.0
				if soft > 0.0:
					a = clampf((1.0 - d) / soft, 0.0, 1.0)
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(col, a * col.a))

func _zeljko_img() -> Image:
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.62, 0.55, 0.5))
	var rng := RandomNumberGenerator.new(); rng.seed = 666
	# prljava, blijeda koža
	for i in 900:
		_ellipse(img, Vector2(rng.randf() * s, rng.randf() * s), Vector2(rng.randf_range(2, 9), rng.randf_range(2, 9)), Color(0.35, 0.3, 0.25, 0.25), 1.0)
	# kosa / čelo sjena
	_ellipse(img, Vector2(128, 10), Vector2(140, 55), Color(0.08, 0.06, 0.05), 0.4)
	# duboke, crne oči
	for ex in [84.0, 172.0]:
		_ellipse(img, Vector2(ex, 108), Vector2(34, 26), Color(0.2, 0.08, 0.06, 0.9), 0.8)
		_ellipse(img, Vector2(ex, 108), Vector2(20, 16), Color(0.0, 0.0, 0.0), 0.3)
		_ellipse(img, Vector2(ex + 3, 106), Vector2(3, 3), Color(0.9, 0.85, 0.7), 0.5)
	# nos
	_ellipse(img, Vector2(128, 150), Vector2(10, 18), Color(0.3, 0.2, 0.18, 0.6), 0.8)
	# preširok osmijeh
	for x in range(40, 216):
		var u := (x - 128.0) / 88.0
		var y := 172.0 + 26.0 * (1.0 - u * u) - 14.0 * u * u
		_ellipse(img, Vector2(x, y), Vector2(3, 12 * (1.0 - absf(u)) + 3), Color(0.05, 0.0, 0.0), 0.2)
	for k in 14:
		var x := 62 + k * 10
		_ellipse(img, Vector2(x, 178 + 22 * (1.0 - pow((x - 128.0) / 88.0, 2)) - 14 * pow((x - 128.0) / 88.0, 2)), Vector2(3, 6), Color(0.85, 0.8, 0.6), 0.3)
	# krv
	for i in 6:
		var x := rng.randf_range(60, 200)
		for y in range(200, 256):
			_ellipse(img, Vector2(x + sin(y * 0.2) * 2, y), Vector2(2, 2), Color(0.35, 0.0, 0.0, 0.8), 0.5)
	return img

func _damir_img() -> Image:
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.86, 0.7, 0.6))
	_ellipse(img, Vector2(128, 0), Vector2(150, 60), Color(0.28, 0.18, 0.1), 0.3)
	for ex in [88.0, 168.0]:
		_ellipse(img, Vector2(ex, 112), Vector2(18, 11), Color(1, 1, 1), 0.2)
		_ellipse(img, Vector2(ex, 112), Vector2(8, 8), Color(0.25, 0.15, 0.08), 0.2)
		_ellipse(img, Vector2(ex, 90), Vector2(22, 4), Color(0.28, 0.18, 0.1), 0.3)
		_ellipse(img, Vector2(ex, 140), Vector2(6, 16), Color(0.6, 0.7, 0.85, 0.35), 0.8)
	_ellipse(img, Vector2(128, 150), Vector2(8, 12), Color(0.7, 0.5, 0.45, 0.6), 0.8)
	_ellipse(img, Vector2(128, 192), Vector2(22, 8), Color(0.45, 0.15, 0.15), 0.4)
	return img
