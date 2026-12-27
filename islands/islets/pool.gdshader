shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

varying vec4 shade;
void vertex() {
	shade = INSTANCE_CUSTOM;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	ALBEDO = OUTPUT_IS_SRGB ? shade.rgb : pow(shade.rgb,vec3(2.2));
	ALPHA = (1.0-smoothstep(0.02,1.0,dot(p,p))) * shade.a;
}
