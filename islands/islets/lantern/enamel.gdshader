shader_type spatial;
render_mode unshaded, cull_back;

// 同一套着色覆盖陶瓷、鎏金、木胎、镜面和织物。第 0 通道为固定装饰，1～3 对应三件景物。
uniform bool carved = false;
uniform vec3 awake = vec3(0.0);
uniform vec3 pulse = vec3(0.0);
uniform vec4 first = vec4(0.0);
uniform vec4 second = vec4(0.0);
uniform vec4 third = vec4(0.0);
varying vec3 tint;
varying vec3 world;
varying vec3 surface;
varying vec3 uvw;
varying vec4 state;

float pool(vec3 here,vec4 light) {
	vec3 d = (here-light.xyz)*vec3(0.0067,0.0043,0.0067);
	float glow = max(0.0,1.0-dot(d,d));
	return glow*glow*light.w;
}
void vertex() {
	vec4 part = carved ? COLOR : INSTANCE_CUSTOM;
	float code = floor(part.a*255.0+0.5);
	float kind = floor(code*0.25);
	float channel = mod(code,4.0);
	float on = channel < 0.5 ? 1.0 : (channel < 1.5 ? awake.x : (channel < 2.5 ? awake.y : awake.z));
	float tap = channel < 0.5 ? 0.0 : (channel < 1.5 ? pulse.x : (channel < 2.5 ? pulse.y : pulse.z));
	tint = part.rgb;
	uvw = VERTEX;
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	vec3 x = MODEL_MATRIX[0].xyz;
	vec3 y = MODEL_MATRIX[1].xyz;
	vec3 z = MODEL_MATRIX[2].xyz;
	// 关节缩放后仍沿真正的切平面反射，不把压扁的盘子照成圆球。
	surface = normalize(cross(y,z)*NORMAL.x+cross(z,x)*NORMAL.y+cross(x,y)*NORMAL.z);
	float lantern = pool(world,first)+pool(world,second)+pool(world,third);
	state = vec4(kind,on,tap,lantern);
}
void fragment() {
	vec3 n = normalize(surface);
	vec3 eye = normalize(CAMERA_POSITION_WORLD-world);
	vec3 light = normalize(vec3(-0.61,0.92,0.57));
	float k = state.x;
	float on = state.y;
	float tap = state.z;
	float lamp = state.w;
	float sky = clamp(n.y*0.52+0.51,0.0,1.0);
	float sun = clamp(dot(n,light)*0.69+0.35,0.0,1.0);
	float rim = 1.0-clamp(dot(eye,n),0.0,1.0);
	float spec = max(0.0,dot(n,normalize(eye+light)));
	float luma = dot(tint,vec3(0.254,0.656,0.09));
	// 没上过的课程仍有彩色泥胎与深色五官；光源熄灭，不抹掉玩具的形状。
	vec3 bisque = mix(vec3(0.91,0.89,0.96)*luma+vec3(0.034,0.037,0.061),tint,0.49);
	vec3 paint = mix(bisque,tint,clamp(on+tap*0.56,0.0,1.0));
	float lustre = 0.25;
	float self_light = 0.0;
	if (k>0.5 && k<1.5) {
		lustre = 0.68;
	} else if (k>1.5 && k<2.5) {
		// 弧形金边映出上下两条明暗相间的窗带。
		float band = reflect(-eye,n).y;
		paint *= 0.84+0.14*smoothstep(-0.85,0.19,band)+0.25*(1.0-smoothstep(0.27,0.47,abs(band-0.36)));
		lustre = 1.05;
	} else if (k>2.5 && k<3.5) {
		lustre = 0.5;
		self_light = on*0.76+tap*0.53;
	} else if (k>3.5 && k<4.5) {
		float ring = length(uvw.xz);
		float fibre = sin(uvw.y*3.3+sin(uvw.z*0.074+uvw.x*0.047)*2.4+ring*0.52);
		paint *= 0.982+fibre*0.032+0.022*sin(uvw.y*1.34+uvw.x*0.069+ring*1.7);
	} else if (k>4.5 && k<5.5) {
		vec3 pane = reflect(-eye,n);
		float beam = pane.x+pane.y*0.47+uvw.x*0.51+uvw.z*0.21;
		float bar = 1.0-smoothstep(0.035,0.115,abs(beam+0.35));
		bar += 1.0-smoothstep(0.07,0.24,abs(beam+0.076));
		paint = mix(paint,vec3(0.99,0.97,0.93),bar*0.58);
		lustre = 0.97;
	} else if (k>5.5 && k<6.5) {
		float ring = sin(uvw.z*33.0+sin(uvw.x*10.0)*2.23);
		paint += vec3(0.065,0.091,0.089)*smoothstep(0.76,1.0,ring);
		lustre = 0.79;
	} else if (k>6.5 && k<7.5) {
		paint = mix(paint*0.49,paint+vec3(0.19,0.115,0.03),clamp(on+tap*0.55,0.0,1.0));
		self_light = 0.5*on+tap*0.37;
		lustre = 1.0;
	} else if (k>7.5 && k<8.5) {
		paint *= 0.986+0.03*cos(uvw.x*38.0)*cos((uvw.y+uvw.z)*38.0);
		lustre = 0.05;
	} else if (k>8.5 && k<9.5) {
		self_light = 0.31+0.46*max(awake.x,max(awake.y,awake.z))+0.37*max(pulse.x,max(pulse.y,pulse.z));
		lustre = 0.8;
	} else if (k>9.5) {
		// 小转盘边上的蛋白石灯带在本课完成后保持暖亮。
		float lit = clamp(on+tap*0.66,0.0,1.0);
		paint = mix(vec3(0.74,0.71,0.79),vec3(1.0,0.72,0.23),lit);
		self_light = 0.97*lit;
		lustre = 0.76;
	}
	vec3 diffuse = vec3(0.605,0.567,0.628)+vec3(0.195,0.219,0.233)*sky+vec3(0.341,0.306,0.218)*sun;
	vec3 result = paint*diffuse*(0.91+0.09*on);
	result += vec3(0.052,0.034,0.031)*(1.0-sky);
	result += vec3(1.0,0.96,0.87)*(pow(spec,13.0)*0.079+pow(spec,62.0)*(lustre*0.32+0.061));
	result += vec3(0.175,0.163,0.139)*rim*rim*(0.58+sky*0.63);
	result += vec3(0.153,0.095,0.037)*lamp*(0.72+0.26*sky);
	result += vec3(0.145,0.086,0.043)*tap;
	result = mix(result,paint*1.12+vec3(0.148,0.115,0.088),clamp(self_light,0.0,0.93));
	// 保留奶油和白瓷的细节，避免三个光源同亮时出现大块纯白。
	vec3 hi = max(result-0.874,vec3(0.0));
	result = min(result,vec3(0.874))+hi/(1.0+hi*7.3);
	ALBEDO = OUTPUT_IS_SRGB ? result : pow(result,vec3(2.2));
}
