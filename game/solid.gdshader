shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// painted look: soft colour mottling and grain, darker bases, a thin moonlit rim
varying vec3 local;
varying vec3 world;
varying vec3 world_n;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.71))) * 43758.55); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float blotch = noise(local * 2.3);
	float fine = noise(local * 17.0);
	float fade = clamp(1.0 - length(VERTEX) / 30.0, 0.0, 1.0);
	c *= 0.86 + blotch * 0.26 + (fine - 0.5) * 0.2 * fade;
	float side = 1.0 - smoothstep(0.5, 0.9, abs(world_n.y));
	c *= mix(1.0, mix(0.68, 1.0, smoothstep(0.0, 0.9, world.y)), side);
	ALBEDO = c;
	ROUGHNESS = 0.62 + fine * 0.2;
	SPECULAR = 0.4;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
