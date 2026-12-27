shader_type spatial;
render_mode unshaded, cull_back;

// 顶点携带每一块珐琅的色彩和抛光程度。窗格反光随法线移动，不能跟着图案一起转。
uniform vec3 lamp = vec3(1.0,0.84,0.54);
uniform float lit = 0.0;
varying vec3 direction;
varying vec3 local_pos;

void vertex(){
	direction = mat3(MODEL_MATRIX)*NORMAL;
	local_pos = VERTEX;
}

void fragment(){
	vec3 n = normalize(direction);
	vec3 key = normalize(vec3(-0.57,0.76,0.69));
	vec3 eye = vec3(0.0,0.0,1.0);
	float metal = UV2.x;
	float light = max(0.0,dot(key,n)*0.67+0.33);
	float sky = max(n.y*0.5+0.5,0.0);
	float fresnel = 1.0-max(n.z,0.0);
	vec3 source = COLOR.rgb;
	float grain = sin(0.54*local_pos.y+0.76*sin(0.078*local_pos.x)+0.1*local_pos.z);
	source *= 1.0+grain*0.018*(1.0-smoothstep(0.18,0.42,metal));
	vec3 tone = vec3(0.6,0.50,0.52)+sky*vec3(0.135,0.19,0.22)+light*vec3(0.44,0.415,0.365);
	vec3 body = tone*source*UV2.y;
	vec3 reflected = reflect(-eye,n);
	float window = (1.0-smoothstep(0.02,0.155,abs(reflected.x+0.61)))*smoothstep(0.25,0.69,reflected.z);
	window *= 1.0-smoothstep(0.3,0.65,abs(reflected.y-0.2));
	float focus = max(0.0,dot(n,normalize(key+eye)));
	float shine = pow(focus,18.0)*0.125 + metal*(0.41*pow(focus,84.0)+0.24*window);
	body += vec3(1.0,0.945,0.83)*shine;
	body += fresnel*fresnel*(0.1+sky*0.1)*mix(vec3(0.62,0.74,0.99),lamp,lit*.45);
	body += (1.0-sky)*vec3(0.057,0.022,0.01);
	body += lamp*(0.024+0.056*metal)*lit*max(0.0,n.z);
	vec3 peak = max(body-vec3(0.89),vec3(0.0));
	vec3 c = min(body,vec3(0.89))+peak/(vec3(1.0)+peak*8.0);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
}
