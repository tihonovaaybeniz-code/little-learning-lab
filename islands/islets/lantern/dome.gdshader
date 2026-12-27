shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;

// 两层玻璃共用吹制轮廓。远壁淡染背景，近壁绘出菲涅耳边缘、窗格高光和罩内的柔光。
uniform bool inner = false;
uniform vec3 mist = vec3(0.62,0.84,0.94);
uniform vec4 first = vec4(0.0);
uniform vec4 second = vec4(0.0);
uniform vec4 third = vec4(0.0);
uniform float greeting = 0.0;
// 同一种透明渲染模式下，桌面接触影、灯塔光束各保留专用材质与原来的层级。
uniform bool base_shadow = false;
uniform bool beam_only = false;
uniform float power = 0.0;
varying vec3 glass;
varying vec3 sight;
varying vec3 position;
varying float reflected;

float aura(vec3 p,vec3 view,vec4 light) {
	vec3 d = cross(view,(light.xyz-p))*0.0102;
	float edge = max(0.0,1.0-dot(d,d));
	return light.w*edge*edge;
}
void vertex() {
	if (base_shadow || beam_only) {
		glass = vec3(0.0);
		position = vec3(0.0);
		sight = vec3(0.0);
		// 光束与玻璃不会同时使用这一路插值。只在光束的顶点上计算亮度渐变。
		reflected = 0.0;
		if (beam_only) {
			reflected = clamp(0.5+VERTEX.y*0.5,0.0,1.0);
		}
	} else {
		glass = NORMAL;
		position = VERTEX;
		sight = normalize(CAMERA_POSITION_WORLD-VERTEX);
		reflected = aura(position,sight,first)+aura(position,sight,second)+aura(position,sight,third);
	}
}
void fragment() {
	if (base_shadow) {
		vec2 p = 2.0*UV-1.0;
		float d = dot(p,p);
		float contact = 1.0-smoothstep(0.48,0.89,d);
		float penumbra = 1.0-smoothstep(0.65,1.0,d);
		ALBEDO = vec3(0.35,0.152,0.176);
		ALPHA = contact*0.27+penumbra*0.184;
	} else if (beam_only) {
		ALBEDO = vec3(1.0,0.92,0.55);
		ALPHA = (0.065+power*0.46)*smoothstep(0.02,0.9,reflected);
	} else {
		vec3 n = normalize(glass);
		vec3 eye = normalize(sight);
		float edge = 1.0-clamp(dot(n,eye),0.0,1.0);
		float fresnel = edge*edge;
		float crown = smoothstep(114.0,310.0,position.y);
		vec3 colour = mist;
		float opacity;
		if (inner) {
			opacity = 0.15+0.20*crown+0.16*fresnel;
			colour = mix(mist,vec3(1.0,0.91,0.72),0.22*reflected);
			colour += 0.069*crown;
		} else {
			vec3 ray = reflect(-eye,n);
			float pane = ray.x+ray.y*0.123;
			float left = (1.0-smoothstep(0.035,0.097,abs(pane+0.824)))*smoothstep(0.18,0.35,ray.z);
			left *= smoothstep(0.07,0.36,ray.y)*(1.0-smoothstep(0.53,0.76,ray.y));
			float left2 = (1.0-smoothstep(0.008,0.033,abs(pane+0.949)))*smoothstep(-0.13,0.18,ray.y);
			left2 *= (1.0-smoothstep(0.39,0.55,ray.y))*smoothstep(-0.29,-0.02,ray.z);
			float stripe = 1.0-smoothstep(0.018,0.079,abs(ray.x-0.89));
			stripe *= smoothstep(-0.52,-0.08,ray.z)*smoothstep(-0.38,0.22,ray.y);
			float rim = 1.0-smoothstep(0.0,0.056,abs(edge-0.73));
			float seal = (1.0-smoothstep(0.6,2.35,abs(position.y-15.0)))*0.28;
			float gleam = 0.57*left+0.46*left2+0.33*stripe+0.38*rim+seal;
			float outline = smoothstep(0.80,0.97,edge);
			colour = mix(mist,vec3(1.0,0.994,0.958),clamp(gleam*2.5+0.19,0.0,1.0));
			colour = mix(colour,vec3(0.30,0.57,0.71),0.68*outline);
			float fire = reflected*0.055+fresnel*greeting*0.24;
			opacity = 0.018+0.245*fresnel+gleam+outline*0.42;
			colour = mix(colour,vec3(1.0,0.815,0.38),fire/(opacity+fire));
			opacity += fire;
		}
		ALBEDO = OUTPUT_IS_SRGB ? colour : pow(colour,vec3(2.2));
		ALPHA = clamp(opacity,0.0,0.94);
	}
}
