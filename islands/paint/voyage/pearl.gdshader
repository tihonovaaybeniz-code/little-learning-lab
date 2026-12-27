shader_type spatial;
render_mode unshaded, cull_back;

// 同一幅画沿局部坐标投到实体两侧。笔迹取自变形前的 UV，尾、鳍、触腕再怎么摆也不会滑动。
uniform sampler2D painted : repeat_disable, filter_linear;
uniform vec3 tint = vec3(1.0, 0.6, 0.2);
uniform float species = 0.0;
uniform float beat = 0.0;
uniform float strength = 0.0;
uniform float blink = 0.0;
uniform float nibble = 0.0;
uniform float tide = 0.0;
uniform float depth_mix = 0.0;
uniform vec3 water_color = vec3(0.24, 0.68, 0.78);
uniform float wet = 0.0;
// 地景和伙伴共享同一套顶点属性。地景只读自己的潮汐参数，不采样孩子的画。
uniform bool seabed = false;
uniform float move = 1.0;
uniform float wake = 0.0;

varying vec3 surface_n;
varying vec3 spot;
varying vec4 part;
varying float glow;

vec2 turn(vec2 v, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec2(c*v.x - s*v.y, s*v.x + c*v.y);
}

void vertex() {
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	if (seabed) {
		// 地景沿用颜色和亮度插值，第四分量区分沙床；水纹以世界坐标为准。
		float u = UV2.y;
		glow = UV2.x==9.0 ? 1.0 : 0.0;
		part = vec4(COLOR.rgb,UV2.x==10.0 ? 1.0 : 0.0);
		if (UV2.x==8.0) {
			float a = tide*1.31 + 0.012*p.x - u*1.42;
			p.x += move * 19.0 * u*u * sin(a);
			p.z += move * 8.0 * u*u * cos(a);
			n.y -= n.x * move * 0.11 * cos(a);
		}
		spot=(MODEL_MATRIX*vec4(p,1.0)).xyz;
	} else {
		float joint = UV2.x;
		float k = UV2.y;
		float side = sign(p.x);
		float wave = sin(beat);
		float breath = strength * wave;
		float flap = 0.0;
		part = COLOR;
		spot = p;
		glow = 0.0;
		if (joint == 5.0) {
			p.y = mix(p.y, k, blink * 0.96);
		} else if (joint == 6.0) {
			p.y += (p.y-k) * nibble * 0.84;
		}
		// 画板静止时各变形量本就为零，只有灯笼鱼的发光部件需要保留基础亮度。
		if (strength == 0.0) {
			if (joint == 7.0 && (species == 0.0 || species == 9.0)) {
				glow = smoothstep(166.0, 225.0, p.x) * 0.76;
			}
		} else if (species == 0.0 || species == 9.0) {
			float tail = clamp((87.0-p.x)*0.00248, 0.0, 1.0);
			float a = beat + p.x * 0.0106;
			float bend = 81.0 * tail * tail * strength;
			p.z += bend * sin(a);
			p.y += bend * 0.087 * cos(a);
			n.x -= n.z * (0.0106*bend*cos(a) - 0.402*tail*strength*sin(a));
			if (joint == 1.0) {
				flap = smoothstep(54.0, 114.0, abs(p.z)) * strength;
				p.y += 9.0 * flap * sin(beat+0.7);
				p.z += sign(p.z)*flap*6.0*cos(beat);
			}
			if (joint == 7.0) {
				float sway = smoothstep(52.0, 192.0, p.x);
				p.x += 8.0 * sway * breath;
				p.y += 7.0 * sway * cos(beat)*strength;
				glow = smoothstep(166.0, 225.0, p.x) * (0.76 + 0.18 * breath);
			}
		} else if (species == 1.0) {
			if (joint == 1.0) {
				float a = beat + (p.x < 0.0 ? 2.4 : 0.0);
				flap = smoothstep(75.0, 182.0, abs(p.y)) * strength;
				p.x += 26.0 * flap * cos(a);
				p.z -= 37.0 * flap * sin(a);
				n.y += sign(p.y) * n.z * 0.35 * flap * sin(a);
			}
		} else if (species == 2.0) {
			float bell = 0.079 * breath;
			p.xz *= 1.0 - bell;
			p.y += (p.y * 0.53 + 57.0) * bell;
			if (joint == 2.0) {
				flap = smoothstep(0.1, 1.0, k) * strength;
				p.x += 28.0 * sin(beat + p.y * 0.019) * flap;
				p.z += 15.0 * sin(beat + p.x * 0.021) * flap;
				n.y += n.x * 0.29 * flap * cos(beat+p.y*0.019);
			}
		} else if (species == 3.0) {
			if (joint == 4.0) {
				vec2 base = vec2(125.0 * side, 8.0);
				float a = side * 0.105 * sin(0.5*beat + side) * strength;
				p.xy = base + turn(p.xy-base,a);
				n.xy = turn(n.xy,a);
			} else if (joint == 3.0) {
				flap = smoothstep(0.2, 1.0, k) * strength;
				float a = beat + p.x * 0.085;
				p.y += 13.0 * flap * sin(a);
				p.x += 12.0 * flap * cos(a);
			}
		} else if (species == 4.0) {
			if (joint == 2.0) {
				flap = smoothstep(0.23, 1.0, k) * strength;
				float a = beat + p.x * 0.018 - k * 3.4;
				p.y += 21.0 * flap * sin(a);
				p.x += 17.0 * flap * cos(a);
				p.z += 21.0 * flap * sin(a+0.8);
				n.xy = turn(n.xy,0.22*flap*cos(a));
			} else {
				p.y *= 1.0+0.027*breath;
			}
		} else if (species == 5.0) {
			if (joint == 1.0) {
				flap = smoothstep(72.0, 204.0, length(p.xy)) * strength;
				float a = beat + dot(p.xy,vec2(0.014,0.009));
				p.z += 35.0 * flap * sin(a);
				p.xy *= 1.0 + 0.055 * flap * cos(a);
				n.xy -= 0.22 * sin(a) * flap * n.z * p.xy * 0.005;
			}
		} else if (species == 6.0) {
			float tail = clamp((53.0-p.x)*0.00276, 0.0, 1.0);
			float a = beat + p.x * 0.008;
			float bend = 54.0 * tail * tail * strength;
			p.y += bend * sin(a);
			p.z += bend * 0.37 * cos(a);
			n.x -= n.y*(0.008*bend*cos(a)-0.298*tail*strength*sin(a));
			if (joint == 1.0) {
				flap = smoothstep(44.0, 108.0, abs(p.z)) * strength;
				p.z += 20.0 * flap * sign(p.z) * cos(beat);
				p.y += 16.0 * flap * sin(beat);
			}
		} else if (species == 7.0) {
			if (joint == 2.0) {
				flap = smoothstep(0.1, 1.0, k)*strength;
				p.z += 37.0*flap*sin(beat-k);
				p.x += 11.0*flap*cos(beat-2.0*k);
			} else if (joint == 1.0) {
				p.z += 15.0 * breath * smoothstep(78.0,136.0,-p.x);
			}
		} else if (species == 8.0) {
			float wing = clamp((abs(p.y)-55.0)/138.0,0.0,1.0);
			float a = beat - 1.8*wing;
			float bend = 89.0 * wing * wing * strength;
			p.z += bend * sin(a);
			p.y -= sign(p.y) * 0.23*bend*abs(sin(a));
			n.y -= n.z*sign(p.y)*(1.29*wing*strength*sin(a)-0.013*bend*cos(a));
			if (joint == 2.0) {
				p.y += 37.0 * k*k * sin(beat-k*2.0)*strength;
			}
		}
	}
	VERTEX = p;
	surface_n = normalize(mat3(MODEL_MATRIX) * n);
}

void fragment() {
	if (seabed) {
		vec3 n = normalize(surface_n);
		vec3 base = part.rgb;
		float sparkle = glow;
		float sand = part.a;
		vec3 lamp = normalize(vec3(-0.52,0.84,0.52));
		float shade = clamp(dot(n,lamp)*0.68+0.32,0.0,1.0);
		float sky = clamp(n.y*0.5+0.5,0.0,1.0);
		float rim = 1.0-clamp(n.z,0.0,1.0);
		float gloss = max(0.0,dot(n,normalize(lamp+vec3(0.0,0.0,1.0))));
		vec2 pos = vec2(spot.x*0.022,spot.z*0.029+spot.y*0.028);
		float river = sin(pos.y+0.8*tide+sin(pos.x*0.74+0.55*tide));
		river += 0.86*cos(pos.x*1.4+0.77*pos.y-0.64*tide);
		float light = smoothstep(0.74,1.0,1.0-abs(river))*0.082;
		float path = 0.028 * sin(pos.y*2.0+sin(pos.x)*1.4);
		vec3 c = base*(vec3(0.58,0.60,0.67)+sky*0.12+vec3(0.37,0.35,0.29)*shade);
		c += vec3(0.88,0.99,1.0)*(rim*rim*0.12 + light*sky + sand*path);
		c += vec3(1.0,0.97,0.89)*pow(gloss,32.0)*0.23*(1.0-sand);
		c = mix(c,water_color,smoothstep(282.0,800.0,-spot.z)*0.36);
		c += vec3(0.24,0.23,0.17)*sparkle*(0.83+0.13*sin(tide*2.1+spot.x*0.07)+0.75*wake);
		vec3 high = max(c-vec3(0.89), vec3(0.0));
		c = min(c,vec3(0.89))+high/(vec3(1.0)+high*8.5);
		ALBEDO=OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
	} else {
		vec3 n = normalize(surface_n);
		float sky = n.y * 0.5 + 0.5;
		float mask = step(0.01, part.a);
		vec3 base = mix(part.rgb, tint, part.a);
		// 鲸鱼腹部和圆鱼下颚略浅。所有分区都在笔迹之下，白色笔仍能盖住底色。
		float chin = smoothstep(42.0, 148.0, -spot.y);
		float cream = species==6.0 ? 0.78*smoothstep(32.0,100.0,-spot.y) : 0.19*chin;
		base = mix(base,vec3(1.0,0.95,0.78),cream*mask);
		vec4 ink = texture(painted,UV);
		vec3 dye = ink.rgb/max(0.0001,ink.a);
		base = mix(base,dye,ink.a*mask);
		vec3 sun = normalize(vec3(-0.48,0.83,0.75));
		float diffuse = max(0.0,dot(n,sun)*0.68+0.32);
		float edge = 1.0-clamp(n.z,0.0,1.0);
		float p = max(0.0,dot(n,normalize(sun+vec3(0.0,0.0,1.0))));
		float spec = pow(p,22.0)*0.104+pow(p,91.0)*0.31;
		float tooth = sin(spot.x*1.97+spot.y*1.71)*sin(spot.z*2.07-spot.x*0.65);
		float caustic = 0.0;
		if (wet > 0.0) {
			float ray = sin(spot.x*0.037+tide)+sin(spot.y*0.049-tide*0.8+sin(spot.x*0.023));
			caustic = smoothstep(0.68,1.0,1.0-abs(ray))*0.052*wet;
		}
		vec3 c = base*(vec3(0.64,0.61,0.68)+sky*vec3(0.155,0.17,0.17)+diffuse*vec3(0.312,0.303,0.25));
		c += base*(0.011*tooth+caustic)*mask;
		c += vec3(1.0,0.965,0.87)*spec*(0.4+mask*0.6);
		c += (vec3(0.09,0.158,0.19)+sky*0.17)*edge*edge;
		c += (1.0-sky)*vec3(0.046,0.037,0.029);
		c = mix(c, water_color, depth_mix);
		c += vec3(0.26,0.225,0.096)*glow;
		vec3 high = max(c-vec3(0.89), vec3(0.0));
		c = min(c,vec3(0.89))+high/(vec3(1.0)+high*8.5);
		ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
	}
}
