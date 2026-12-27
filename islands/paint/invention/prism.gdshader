shader_type spatial;
render_mode unshaded, cull_back;

// 坐标系与 layout.gd 一致，镜片内每个像素只查一次折回后的扇面。
// 筒头和灵感簿的小镜仍然使用原笔迹，缩小时无需逐瓣生成额外贴图。
uniform sampler2D pigment : repeat_disable, filter_linear;
uniform vec2 source_uv;
uniform float half_wedge = 0.52359878;
uniform float light_kind = 0.0;
uniform float opening = 1.0;
uniform float shimmer = 0.0;
uniform float miniature = 0.0;
varying vec3 eye_x;
varying vec3 eye_y;
varying vec3 glass_normal;

void vertex(){
	eye_x = normalize(MODEL_MATRIX[0].xyz);
	eye_y = -normalize(MODEL_MATRIX[1].xyz);
	glass_normal = mat3(MODEL_MATRIX)*NORMAL;
}

void fragment(){
	vec2 q = UV*2.0-1.0;
	float radius = length(q);
	float angle = atan(q.y, q.x+0.000001)+1.57079633;
	float slice = mod(angle+half_wedge,2.0*half_wedge)-half_wedge;
	float folded = abs(slice);
	vec2 axis = vec2(cos(folded),sin(folded));
	vec2 coords = axis*radius*source_uv.x+vec2(source_uv.y);
	vec2 world = (q.x*eye_x+q.y*eye_y).xy;
	vec3 n = normalize(glass_normal);
	float night = 1.0-step(0.5,abs(light_kind-1.0));
	float sea = step(1.5,light_kind);
	vec3 middle = mix(vec3(1.0,0.986,0.913),vec3(0.93,1.0,0.99),sea);
	vec3 edge = mix(vec3(1.0,0.819,0.704),vec3(0.45,0.84,0.91),sea);
	middle = mix(middle,vec3(0.16,0.21,0.42),night);
	edge = mix(edge,vec3(0.203,0.121,0.371),night);
	vec3 base = mix(middle,edge,smoothstep(0.15,1.12,radius)*0.79);
	// 浅浅的镜棱在边缘最清楚，画笔走过时自然被盖住。
	float fan = folded/half_wedge;
	float seam = min(fan,1.0-fan)*radius*half_wedge;
	float hairline = 1.0-smoothstep(0.0005,0.005,seam);
	base += (0.015-0.034*fan+hairline*0.102)*smoothstep(0.10,0.98,radius);
	float fillet = 1.0-smoothstep(0.002,0.007,abs(radius-0.944));
	base += fillet*vec3(0.112,0.124,0.132);
	float rim = smoothstep(0.85,1.0,radius);
	base *= 1.0-0.176*rim;

	vec4 deposit = texture(pigment,coords);
	// 用边缘的高低差制造圆鼓鼓的漆面。反射后的切向法线必须一并反向。
	vec2 dx = vec2(0.0055,0.0);
	vec2 dy = dx.yx;
	float l = texture(pigment,coords-dx).a;
	float r = texture(pigment,coords+dx).a;
	float t = texture(pigment,coords-dy).a;
	float b = texture(pigment,coords+dy).a;
	vec2 slope = vec2(l-r,t-b);
	vec2 radial = q/max(0.0001,radius);
	vec2 across = vec2(-radial.y,radial.x);
	vec2 local = dot(slope,axis)*radial+sign(slice)*dot(slope,vec2(-axis.y,axis.x))*across;
	vec3 relief = normalize(n+0.66*(eye_x*local.x+eye_y*local.y));
	vec3 key = normalize(vec3(-0.62,0.74,0.65));
	float bright = max(0.0,dot(relief,key));
	float polished = pow(max(0.0,dot(relief,normalize(key+vec3(0.0,0.0,1.0)))),24.0);
	float border = max(0.0,deposit.a-min(min(l,r),min(t,b)));
	vec3 ink = clamp(deposit.rgb/max(0.3,deposit.a),vec3(0.0),vec3(1.0));
	ink = mix(ink,ink*vec3(0.89,1.03,1.13),0.54*sea);
	ink *= 0.89+bright*0.25+night*0.095;
	ink += vec3(1.0,0.937,0.81)*(polished*0.34+0.033*night);
	ink += border*vec3(0.039,0.021,0.008);
	float front = opening*1.29-0.105;
	float reveal = 1.0-smoothstep(front-0.066,front+0.035,radius);
	float halo = (l+r+t+b)*0.23*(1.0-deposit.a)*reveal;
	base *= 1.0-halo*0.29*(1.0-night);
	base += halo*ink*0.42*night;
	vec3 c = mix(base,ink,reveal*smoothstep(0.06,0.94,deposit.a));

	// 弧形窗光固定在工房上方。转动真实镜筒时，花纹转过光带，光带不跟着花纹飞走。
	float arc = 1.0-smoothstep(0.004,0.023,abs(radius-0.912));
	arc *= smoothstep(0.71,1.04,world.y-world.x*0.6);
	float pane = 1.0-smoothstep(0.024,0.153,abs(world.x+0.62-world.y*0.31));
	pane += 0.54*(1.0-smoothstep(0.01,0.051,abs(world.x+0.431-world.y*0.31)));
	pane *= 1.0-smoothstep(0.056,0.35,abs(world.y-0.34));
	float edge_ray = 1.0-smoothstep(0.001,0.098,abs(front-radius));
	float light = arc*0.47+pane*0.127+edge_ray*0.141+shimmer*0.065*deposit.a;
	c = mix(c,vec3(1.0,0.986,0.868),clamp(light,0.0,0.59));
	c = clamp(c,vec3(0.0),vec3(1.0));
	c = mix(c,smoothstep(vec3(0.0),vec3(1.0),c),miniature*0.18);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
}
