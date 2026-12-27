shader_type spatial;
render_mode unshaded, cull_back;

uniform float foot = 90.0;
varying vec3 local_p;
varying vec3 world_n;

void vertex() {
	local_p = VERTEX;
	world_n = mat3(MODEL_MATRIX)*NORMAL;
}

void fragment() {
	float radius = length(local_p.xz);
	float angle = atan(local_p.x,local_p.z + 0.0001);
	vec3 n = normalize(world_n);
	float grain = sin(radius*0.51 + 0.6*sin(angle*4.0)+0.6*sin(radius*0.24));
	vec3 wood = mix(vec3(0.97,0.70,0.37),vec3(0.99,0.8,0.51),grain*0.5+0.5);
	wood = mix(wood,vec3(0.90,0.50,0.25),smoothstep(200.0,202.0,radius));
	wood = mix(wood,vec3(1.0,0.88,0.62),1.0-smoothstep(1.1,2.4,abs(radius-189.0)));
	wood = mix(wood,vec3(0.86,0.45,0.21),1.0-smoothstep(0.5,2.5,abs(radius-166.0)));
	float front = 1.0-smoothstep(0.06,0.75,n.y);
	vec3 lip = mix(vec3(0.73,0.33,0.18),vec3(0.91,0.56,0.29),smoothstep(-19.0,-8.0,local_p.y));
	float pin = length(vec2(220.0*abs(mod(angle+0.19634954,0.39269908)-0.19634954),local_p.y+11.5));
	lip = mix(lip,vec3(1.0,0.86,0.5),1.0-smoothstep(6.7,8.4,pin));
	lip = mix(lip,vec3(0.22,0.74,0.72),1.0-smoothstep(4.2,5.5,pin));
	wood = mix(wood,lip,front);
	float shadow = smoothstep(foot-0.8,foot+24.0,radius);
	vec3 c = wood*(0.83+0.17*max(0.0,dot(n,normalize(vec3(-0.4,1.0,0.6)))));
	c *= mix(vec3(0.50,0.39,0.37),vec3(1.0),shadow);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
}
