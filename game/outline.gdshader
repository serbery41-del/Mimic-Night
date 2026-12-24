shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// inverted hull: CUSTOM0 holds a smoothed normal, so hard edges stay closed
uniform float width = 0.018;
void vertex() {
	VERTEX += CUSTOM0.xyz * width;
}
void fragment() {
	ALBEDO = vec3(0.012, 0.008, 0.018);
}
