shader_type canvas_item;
// VHS / found-footage post-process: kromatska aberacija, šum, scanlines, tracking linije, vinjeta.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float intensity = 0.4;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	// valovita traka koja putuje ekranom
	float band = smoothstep(0.0, 0.02, abs(fract(uv.y * 0.5 - t * 0.07) - 0.5) - 0.47);
	float jitter = (hash(vec2(floor(uv.y * 240.0), floor(t * 30.0))) - 0.5) * 0.0025 * intensity;
	uv.x += jitter + (1.0 - band) * 0.004 * intensity;
	float ca = 0.0012 + 0.003 * intensity;
	vec3 col;
	col.r = texture(screen_tex, uv + vec2(ca, 0.0)).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - vec2(ca, 0.0)).b;
	// šum
	float n = hash(uv * vec2(1280.0, 720.0) + fract(t) * 100.0);
	col += (n - 0.5) * (0.05 + 0.08 * intensity);
	// scanlines
	col *= 0.94 + 0.06 * sin(uv.y * 720.0 * 3.14159);
	// tracking linija
	col += (1.0 - band) * 0.04 * intensity;
	// vinjeta
	vec2 v = SCREEN_UV - 0.5;
	col *= 1.0 - dot(v, v) * (1.3 + 0.6 * intensity);
	// blago ispiranje boja (VHS)
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, 0.85);
	COLOR = vec4(col, 1.0);
}
