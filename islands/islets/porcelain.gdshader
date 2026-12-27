shader_type spatial;
render_mode unshaded, cull_back;

// 使用每个积木的颜色与手工布置的软阴影。岛屿的许多小部件因此可以共享一个材质。
varying vec3 tint;
varying vec3 island_normal;
varying float shine;
varying vec2 ground_uv;

void vertex() {
	vec3 x = MODEL_MATRIX[0].xyz;
	vec3 y = MODEL_MATRIX[1].xyz;
	vec3 z = MODEL_MATRIX[2].xyz;
	// 积木轴会被非均匀拉伸。逐轴补偿缩放，保住扁叶子、扭转花瓣和屋檐的高光。
	island_normal = normalize(
		x * (NORMAL.x / max(dot(x,x), 0.00001)) +
		y * (NORMAL.y / max(dot(y,y), 0.00001)) +
		z * (NORMAL.z / max(dot(z,z), 0.00001)));
	tint = INSTANCE_CUSTOM.rgb;
	shine = INSTANCE_CUSTOM.a;
	ground_uv = VERTEX.xz;
}

void fragment() {
	vec3 n = normalize(island_normal);
	vec3 eye = vec3(0.0, 0.6, 0.8);
	vec3 sun = normalize(vec3(-0.55, 0.89, 0.38));
	float sky = clamp(n.y * 0.48 + 0.52, 0.0, 1.0);
	float lit = max(dot(n, sun) * 0.69 + 0.31, 0.0);
	vec3 diffuse = vec3(0.67,0.623,0.66) + vec3(0.16,0.20,0.22) * sky + vec3(0.293,0.261,0.193) * lit;
	float spec = max(0.0, dot(n, normalize(sun + eye)));
	float rim = 1.0 - clamp(dot(eye,n),0.0,1.0);
	float glaze = pow(spec,14.0) * 0.083 + pow(spec,75.0) * (0.11 + 0.14*shine);
	vec3 c = tint * diffuse + vec3(1.0,0.96,0.84) * glaze;
	// 草坡边缘染上苔色，日光从左后方斜落。海面和夜景沿用同一网格。
	if (shine < 0.085 && n.y>0.5) {
		float outer = smoothstep(0.45,1.1,dot(ground_uv,ground_uv));
		vec2 spot = ground_uv + vec2(0.41,0.19);
		float wash = max(0.0,1.0-dot(spot,spot)*0.87);
		if (shine<0.01) {
			c = c * mix(vec3(1.0),vec3(0.86,0.91,0.94),outer) + wash*vec3(0.037,0.014,0.004);
		} else if (shine<0.05) {
			float ripple = sin(ground_uv.y*43.0 + 2.0*sin(ground_uv.x*12.0));
			c += smoothstep(0.86,1.0,ripple)*0.029;
			c = mix(c,vec3(0.49,0.88,0.91),outer*0.47);
		} else {
			c = mix(c,vec3(0.25,0.28,0.66),outer*0.52);
			c += wash*vec3(0.072,0.028,0.05);
		}
	}
	c += vec3(1.0,0.89,0.76) * rim * rim * (0.095 + 0.155 * sky);
	c += (1.0-sky) * vec3(0.052,0.033,0.021);
	c = mix(c, tint * 1.13 + vec3(0.09,0.076,0.044), smoothstep(0.8,1.0,shine) * 0.69);
	// 奶油、薄雪和白瓷表面过亮时平滑滚降，保留弧面细节。
	vec3 hi = max(c - vec3(0.88), vec3(0.0));
	c = min(c,vec3(0.88)) + hi / (vec3(1.0) + hi*7.5);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
}
