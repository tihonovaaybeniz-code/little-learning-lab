shader_type spatial;
render_mode unshaded, cull_back;

// 动态柔光直接在视空间计算，换装界面和冒险共用同一盏主光，不需要实时阴影贴图。
uniform vec3 dye=vec3(1.);
uniform float tint_strength=0.;
uniform float gloss=0.07;
void fragment() {
	vec3 n=normalize(NORMAL);
	vec3 key=normalize(vec3(-.43,.73,.59));
	float diffuse=smoothstep(-.65,.93,dot(n,key));
	vec3 ambient=mix(vec3(.66,.62,.75),vec3(1.12,1.05,.98),diffuse);
	float rim=pow(clamp(1.0-n.z,0.0,1.0),3.2);
	vec3 src=COLOR.rgb;
	float brightness=dot(src,vec3(.3,.59,.11));
	src=mix(src,dye*(.43+brightness*3.35),tint_strength);
	vec3 final_col=src*ambient;
	float shininess=pow(max(0.0,dot(n,normalize(key+vec3(0.,0.,1.)))),28.0);
	final_col+=vec3(1.,.9,.75)*(.14*rim*(.55+.45*diffuse)+gloss*shininess);
	final_col+=vec3(.97,.53,.43)*max(.0,-n.y)*.039;
	if(OUTPUT_IS_SRGB) {
		final_col=mix(12.92*final_col,1.055*pow(max(final_col,vec3(.0)),vec3(1./2.4))-.055,step(vec3(.0031308),final_col));
	}
	ALBEDO=clamp(final_col,vec3(0.),vec3(1.));
}
