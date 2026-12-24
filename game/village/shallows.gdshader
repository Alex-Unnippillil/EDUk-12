shader_type spatial;
render_mode unshaded, cull_back;

uniform float elapsed = 0.0;
uniform vec3 lagoon : source_color = vec3(0.03, 0.43, 0.64);
uniform vec3 shallows : source_color = vec3(0.06, 0.82, 0.78);
varying vec2 coast;

void vertex() {
	coast = VERTEX.xz;
}

void fragment() {
	float x = coast.x;
	float y = coast.y;
	float ripple = sin(y * 14.0 + x * 1.84 + 1.85 * elapsed);
	float wave = sin(2.28 * x - elapsed + 0.74 * ripple);
	float swell = sin(4.05 * y + 0.84 * x + elapsed * 1.43);
	float edge = length((coast + vec2(0.0,1.35)) / vec2(14.6,9.0));
	float shore = edge + (wave + swell) * 0.0086;
	vec3 water = mix(shallows,lagoon,smoothstep(1.02, 1.83, shore));
	float light = ripple + wave * 0.65 + swell * 0.61;
	water += vec3(0.03,0.12,0.09) * smoothstep(1.12, 1.86, light);
	water += vec3(0.35,0.57,0.57) * smoothstep(1.98, 2.21, light);
	water += vec3(0.36,0.45,0.39) * (1.0-smoothstep(1.03,1.07,shore));
	water += vec3(0.11,0.23,0.21) * (1.0-smoothstep(0.001,0.009,abs(shore-1.10)));
	// A soft shadow beneath the jetty costs no light or shadow pass.
	water *= mix(0.58, 1.0, smoothstep(0.86,1.0,max(abs(x)*0.59,abs(y-8.58)*0.44)));
	ALBEDO = water;
}
