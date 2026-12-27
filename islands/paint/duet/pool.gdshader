shader_type canvas_item;
render_mode unshaded;

// 木桌上的彩光取自两层手绘纹样，转轮时一起扫过桌面，不读取背景图。
uniform sampler2D partner : repeat_disable, filter_linear;
uniform vec2 left_rotation = vec2(1.0,0.0);
uniform vec2 right_rotation = vec2(1.0,0.0);
uniform vec3 lamp = vec3(1.0,0.84,0.54);
uniform float power = 1.0;
vec2 local(vec2 p,vec2 cs){
	return vec2(p.x*cs.x-p.y*cs.y,p.x*cs.y+p.y*cs.x);
}
void fragment(){
	vec2 q = vec2(UV.x,1.0-UV.y)*2.0-1.0;
	float radius = dot(q,q);
	float mask = 1.0-smoothstep(.43,1.0,radius);
	vec2 glow = vec2(q.x*(1.0+.21*q.y),q.y)*.48;
	vec4 a = texture(TEXTURE,local(glow,left_rotation)+.5);
	vec4 b = texture(partner,local(glow,right_rotation)+.5);
	float ca = a.a*.53;
	float cb = b.a*.61;
	vec3 projected = mix(mix(lamp,a.rgb,ca),b.rgb,cb);
	COLOR=vec4(projected,power*mask*(.25+.34*max(ca,cb)));
}
