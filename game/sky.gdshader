shader_type sky;
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.99, 78.23, 37.71))) * 43758.55); }
void sky() {
	float up = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(vec3(0.014, 0.018, 0.042), vec3(0.028, 0.045, 0.12), smoothstep(0.02, 0.6, up));
	vec3 cell = floor(EYEDIR * 190.0);
	float h = hash(cell);
	if (h > 0.9965 && up > 0.06) c += vec3(0.85, 0.9, 1.0) * (h - 0.9965) * 260.0 * (0.7 + 0.3 * sin(TIME * 2.0 + h * 900.0)) * smoothstep(0.06, 0.25, up);
	vec3 moon = normalize(vec3(-0.45, 0.42, 0.79));
	float d = distance(EYEDIR, moon);
	float disc = smoothstep(0.052, 0.047, d);
	float crater = 0.82 + 0.18 * step(0.55, hash(floor(EYEDIR * 75.0)));
	c = mix(c, vec3(0.93, 0.92, 0.82) * crater, disc);
	c += vec3(0.16, 0.2, 0.36) * exp(-d * 9.0);
	COLOR = c;
}
