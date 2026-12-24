shader_type spatial;
render_mode unshaded, cull_back;

// Opaque single pass. Distance to the far bank drives the colour and the
// reflections. Habitat supplies a pausable time for each instance of the bay.
uniform vec3 near_water : source_color = vec3(0.065, 0.292, 0.442);
uniform vec3 deep_water : source_color = vec3(0.055, 0.54, 0.643);
uniform vec3 far_water : source_color = vec3(0.24, 0.746, 0.752);
uniform float lake_seconds = -1.0;
varying vec2 lake;
varying vec3 swell;
varying float seconds;

void vertex() {
	lake = VERTEX.xz;
	float t = lake_seconds < 0.0 ? TIME : lake_seconds;
	seconds = t;
	// Broad motion is interpolated across the 52 by 40 lake grid.
	swell.x = sin(dot(lake, vec2(0.89, 1.8)) + 1.2 * t);
	swell.y = sin(dot(lake, vec2(-1.33, 2.32)) - 0.97 * t);
	swell.z = cos(dot(lake, vec2(1.71, 0.91)) + 0.79 * t);
	VERTEX.y += dot(swell, vec3(0.010, 0.007, 0.005));
}

void fragment() {
	float t = seconds;
	float d = -lake.y;
	float x = lake.x;
	float stripe = sin(d * 14.6 + x * 1.24 + t * 1.81 + 1.86 * swell.z);
	float cross_wave = sin(d * 22.31 - x * 3.56 - t * 1.71 + 2.1 * swell.x);
	float fleck = sin(d * 6.73 + x * 5.72 + t * 0.62 + swell.y);
	float surface = stripe + 0.65 * cross_wave + 0.37 * fleck;
	float wave_edge = smoothstep(1.22, 1.79, surface);
	float depth = d + 0.54 * swell.y + 0.16 * surface;
	vec3 water = mix(near_water, deep_water, smoothstep(-6.7, 1.9, depth));
	water = mix(water, far_water, smoothstep(-0.15, 7.3, depth));

	// Dark reflections of the trees and bridge. The narrow lighter strip
	// through the arch gives the sheltered channel depth.
	float bank = smoothstep(4.0, 8.7, depth);
	float projection = 25.6 / max(5.0, CAMERA_POSITION_WORLD.z + d);
	float reflected_x = x * projection + 0.20 * surface + 0.17 * swell.y;
	float sides = smoothstep(6.85, 9.45, abs(x) + 0.27 * stripe - 0.10 * d);
	float arch = 1.0 - smoothstep(1.32, 2.28, abs(reflected_x));
	vec3 shade = mix(vec3(0.009, 0.116, 0.141), vec3(0.024, 0.225, 0.305), arch);
	water = mix(water, shade, 0.68 * max(sides, bank));
	water *= 1.0 + 0.04 * surface + 0.047 * swell.x;
	water += vec3(0.023, 0.082, 0.091) * wave_edge;
	float glint = smoothstep(1.77, 2.0, surface) * smoothstep(-0.37, 0.79, swell.y);
	water += vec3(0.37, 0.51, 0.47) * glint;

	// Broken trails from the three houses, pier and bridge lamps. These are
	// anchored in world space and cost no extra cameras or screen reads.
	vec4 offset = reflected_x - vec4(-7.17, -4.35, 2.55, 7.19);
	vec4 trails = 1.0 - smoothstep(vec4(0.03), vec4(0.77, 0.54, 0.33, 0.87), abs(offset));
	float lamps = dot(trails, vec4(0.81, 0.65, 0.48, 0.92));
	lamps += 0.52 * (1.0 - smoothstep(0.02, 0.47, abs(reflected_x + 5.8)));
	lamps += 0.24 * arch * smoothstep(6.1, 7.6, d);
	float warmth = lamps * smoothstep(2.78, 7.08, d);
	float sparkle = smoothstep(0.42, 1.38, surface + 0.38 * swell.z);
	water += vec3(1.0, 0.442, 0.088) * warmth * (0.153 + 0.8 * sparkle);
	ALBEDO = water;
}
