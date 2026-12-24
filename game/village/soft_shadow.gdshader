shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix;

// Shared, feathered contact shadows for the animated cast and scenic details.
void fragment() {
	vec2 delta = (UV - vec2(0.50)) * 2.0;
	float falloff = max(0.0,1.0-dot(delta,delta));
	ALBEDO = vec3(0.059,0.031,0.097);
	ALPHA = falloff * falloff * 0.38;
}
