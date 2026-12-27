shader_type spatial;
render_mode unshaded, cull_back;

// 单位法线在陶器旋转后参与计算，窗光停在房间一侧，釉斑和笔触随陶器一起转。
uniform sampler2D painted : repeat_enable, filter_linear;
uniform vec3 glaze = vec3(0.87,0.59,0.42);
uniform float shine = 0.25;
uniform float sand = 0.0;
uniform float fired = 0.0;
uniform float heat = 0.0;
uniform float altitude = 0.24;
uniform float lip_margin = 0.001;
varying vec3 world_n;
varying vec3 local_p;

void vertex() {
	world_n = mat3(MODEL_MATRIX) * NORMAL;
	local_p = VERTEX;
}

float grain(vec3 p) {
	vec3 a = fract(floor(p) * vec3(0.1031,0.1030,0.0973));
	a += dot(a,a.yzx + 33.33);
	return fract((a.x+a.y)*a.z);
}

void fragment() {
	vec3 eye = vec3(0.0,sin(altitude),cos(altitude));
	vec3 lamp = normalize(vec3(-0.57,0.75,0.69));
	vec3 n = normalize(world_n);
	vec4 ink = texture(painted,vec2(UV.x,clamp(UV.y,lip_margin,1.0-lip_margin)));
	vec3 base = mix(glaze,ink.rgb,ink.a*UV2.x);
	float speck = grain(local_p * 0.44);
	float micro = grain(local_p * 0.91);
	float groove = sin(local_p.y * 0.56 + 0.4 * sin(18.849556 * UV.x));
	float raw = 1.0-fired;
	base = mix(base,mix(base,vec3(0.94,0.78,0.63),0.09),raw);
	base *= 1.0 + (micro-0.5)*(0.009 + 0.025*raw + 0.026*sand) + groove * (0.004 + 0.006*raw);
	base = mix(base,vec3(0.97,0.73,0.34),smoothstep(0.954,0.984,speck)*sand*0.65);
	base = mix(base,vec3(1.0,0.98,0.84),smoothstep(0.988,0.998,speck)*sand*0.82);
	float sky = n.y*0.5+0.5;
	float daylight = max(0.0,dot(n,lamp)*0.69 + 0.31);
	float edge = 1.0-clamp(dot(eye,n),0.0,1.0);
	vec3 body = base*(vec3(0.61,0.555,0.59)+vec3(0.18,0.21,0.22)*sky+vec3(0.39,0.35,0.32)*daylight);
	float gloss = shine*(0.62+0.38*fired);
	float spec = max(0.0,dot(n,normalize(lamp+eye)));
	float softbox = pow(spec,18.0)*0.11 + pow(spec,80.0)*gloss*0.36;
	// 两道窄窗高光，即使直筒的法线没有仰角，也能看出弧面。
	vec3 reflected = reflect(-eye,n);
	float stripe = 1.0-smoothstep(0.015,0.18,abs(reflected.x+0.71));
	float window = stripe * smoothstep(0.18,0.5,reflected.z) * (1.0-smoothstep(0.36,0.68,abs(reflected.y)));
	softbox += window * gloss * (0.13+0.15*sky);
	body += vec3(1.0,0.93,0.8)*(softbox+edge*edge*(0.06 + 0.18*sky));
	body += vec3(0.08,0.14,0.18)*max(0.0,n.x)*edge;
	body *= UV2.y;
	body += vec3(0.05,0.018,0.012)*(1.0-sky);
	body = mix(body,vec3(1.0,0.42,0.11)+0.43*body,heat*0.85);
	vec3 hi = max(body - vec3(0.875),vec3(0.0));
	vec3 c = min(body,vec3(0.875)) + hi/(vec3(1.0)+hi*7.0);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
}
