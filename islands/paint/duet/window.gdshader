shader_type spatial;
render_mode unshaded, cull_back;

// 前片可以读到后片，但后片不依赖屏幕抓取。双面纹理各保存自己的笔画。
// UV 的 Y 轴朝下，旋转参数为顺时针方向余弦、正弦。
uniform sampler2D marks : repeat_disable, filter_linear;
uniform sampler2D partner : repeat_disable, filter_linear;
uniform vec2 here = vec2(1.0,0.0);
uniform vec2 there = vec2(1.0,0.0);
uniform vec3 lamp = vec3(1.0,0.84,0.54);
uniform vec3 frame_color = vec3(0.88,0.42,0.3);
uniform float foil = 0.0;
uniform float ghost = 0.0;
uniform float closed = 0.0;
uniform float shift = 0.0;
uniform float curve = 0.0;
uniform float shine = 0.0;
uniform float small = 0.0;
varying vec3 direction;

vec2 rotate_here(vec2 point,vec2 cs){
	return vec2(point.x*cs.x-point.y*cs.y,point.x*cs.y+point.y*cs.x);
}

void vertex(){
	direction=mat3(MODEL_MATRIX)*NORMAL;
}

void fragment(){
	vec2 point = 2.0*UV-1.0;
	vec2 across = rotate_here(point,here);
	float rr = dot(point,point);
	// 侧看的视差由两只转盘的实际位置给出，再补偿两片弧面之间微小的高度差。
	vec2 behind = across+vec2(shift,0.0);
	behind.x += curve*(dot(behind,behind)-rr);
	vec2 relative = rotate_here(behind,there);
	vec4 back = texture(partner,relative*0.5+0.5);
	back.a *= 1.0-smoothstep(0.98,1.0,dot(relative,relative));
	float layers = closed*foil;
	float veil = ghost*(1.0-closed);
	float projected = back.a*max(veil,layers);
	vec4 own = texture(marks,UV);
	vec2 rev = vec2(here.x,-here.y);
	vec2 dx = rotate_here(vec2(0.0066,0.0),rev);
	vec2 dy = rotate_here(vec2(0.0,0.0066),rev);
	float l = texture(marks,UV-dx).a;
	float r = texture(marks,UV+dx).a;
	float t = texture(marks,UV-dy).a;
	float b = texture(marks,UV+dy).a;
	float contour = clamp(own.a-min(min(l,r),min(t,b)),0.0,1.0);
	float relief = (r-l)*0.44+(b-t)*0.56;
	vec3 n = normalize(direction);
	float dusk = smoothstep(0.25,0.5,lamp.b-lamp.r);
	vec3 porcelain = mix(vec3(1.0,0.971,0.855),vec3(0.875,0.975,0.975),foil);
	vec3 luminous = mix(vec3(1.0,0.977,0.889),lamp,0.19+0.25*dusk);
	vec3 glass = mix(porcelain,luminous,closed);
	// 边缘有压在铜圈下的暗部。中心略亮，给淡颜色的光珠留出辨识度。
	float ring = smoothstep(0.45,1.0,rr);
	glass = mix(glass,frame_color,0.105*ring);
	glass *= 1.0-0.23*smoothstep(0.83,1.0,rr);
	glass += vec3(0.016,0.018,0.032)*(1.0-rr);
	vec3 rear = back.rgb*(0.98+0.11*closed);
	glass = mix(glass,rear,projected);
	vec2 drop = rotate_here(vec2(0.007+0.01*closed,0.014+0.012*closed),rev);
	float shade = 0.5*texture(marks,UV-drop).a+0.25*(texture(marks,UV-drop-dx).a+texture(marks,UV-drop+dy).a);
	glass *= 1.0-shade*(0.1+0.135*foil);
	// 光带与彩色玻璃相交：背光透过前片，保留两边选色的明暗差异。
	vec3 stained = own.rgb;
	vec3 mixed = 0.385*(stained+rear)+0.32*stained*rear;
	stained = mix(stained,mixed,back.a*layers);
	stained *= mix(vec3(1.0),0.75+lamp*0.35,closed);
	vec3 gold = mix(vec3(0.61,0.32,0.16),vec3(1.0,0.83,0.35),0.57+0.43*relief);
	stained = mix(stained,gold,contour*foil*0.93);
	stained += relief*(0.125+0.062*foil)+vec3(1.0,0.97,0.72)*0.095*(1.0-foil)*closed;
	vec3 c = mix(glass,stained,own.a);
	// 上沿弧光和两格软窗光固定在工房里，转动花纹不带着反光转。
	vec2 room = across+vec2(n.x*0.38,-n.y*0.23);
	float gleam = (1.0-smoothstep(0.006,0.04,abs(rr-0.81)))*smoothstep(0.66,1.03,-across.y-across.x*.42);
	float pane = 1.0-smoothstep(0.008,0.155,abs(room.x+0.56+room.y*.23));
	float slit = 1.0-smoothstep(0.009,0.045,abs(room.x+0.32+room.y*.23));
	float window = (pane+slit*.62)*(1.0-smoothstep(.05,.42,abs(room.y+.26)));
	c = mix(c,vec3(1.0,0.99,0.915),clamp(gleam*.37+window*.115,0.0,.45));
	c += lamp*(shine*.045+0.025*closed*rr);
	c = clamp(c,vec3(0.0),vec3(1.0));
	c = mix(c,smoothstep(vec3(0.0),vec3(1.0),c),small*.18);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
}
