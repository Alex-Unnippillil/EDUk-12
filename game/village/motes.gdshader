shader_type spatial;
render_mode unshaded, cull_disabled;

// The petals move in one static mesh. Their phases and orientations are baked
// into the vertex data to avoid streaming transforms on mobile WebGL.
uniform float elapsed = 0.0;
varying vec3 petal;
void vertex() {
	float t = elapsed*0.80 + UV.x*6.283;
	VERTEX.y += sin(t)*0.22;
	VERTEX.x += sin(t*0.73)*0.32;
	VERTEX.z += cos(t*0.76)*0.28;
	petal = COLOR.rgb;
}
void fragment() {
	ALBEDO = petal;
}
