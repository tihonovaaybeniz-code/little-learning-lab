shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float amount = 0.18;
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	vec3 shade = vec3(0.18,0.21,0.32);
	ALBEDO = OUTPUT_IS_SRGB ? shade : pow(shade,vec3(2.2));
	ALPHA = (1.0-smoothstep(0.0,1.0,dot(p,p)))*amount;
}
