shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// 页底的两圈散射阴影。左封面立起后，相应的影子随之缩回脊线。
uniform float left_width = 1.0;
varying vec4 tint;
void vertex() {
	if (VERTEX.x<0.0 && UV.x<0.5) {
		VERTEX.x *= left_width;
	}
	tint = COLOR;
}
void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? tint.rgb : pow(tint.rgb,vec3(2.2));
	ALPHA = tint.a;
}
