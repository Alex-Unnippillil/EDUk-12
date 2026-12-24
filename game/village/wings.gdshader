shader_type spatial;

// One shared mesh for a painted butterfly. Fold the coloured wings and spots
// about the centre of its body while preserving each tiny rounded silhouette.
uniform float elapsed = 0.0;
void vertex() {
	float side = sign(VERTEX.x);
	if (UV.x > 0.5) {
		float beat = (0.51 + 0.42 * sin(11.7 * elapsed + UV.y)) * side;
		mat2 turn = mat2(vec2(cos(beat),sin(beat)),vec2(-sin(beat),cos(beat)));
		VERTEX.xz = turn * VERTEX.xz;
		NORMAL.xz = turn * NORMAL.xz;
	}
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.67;
}
