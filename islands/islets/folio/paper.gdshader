shader_type spatial;
render_mode unshaded, cull_disabled;

// 书页正反面共用一份有厚度的网格。arc 为扭角、卷曲系数和半本书宽度。
// pose 为本页转角、左右方向、装订板开合时的余弦。固定正面不再作位置变换。
uniform vec3 arc = vec3(0.135, 0.94, 566.0);
uniform vec2 axis_y = vec2(-2.0, 201.0);
uniform vec3 pose = vec3(0.0, 1.0, 1.0);
uniform vec4 limits = vec4(0.0);
uniform vec4 shade = vec4(0.0);
uniform vec3 dogear = vec3(1018.0, 11.7, 0.0);
uniform vec3 petal = vec3(0.93, 0.49, 0.32);
// 封布、折纸和内页采用相同的双面不透明渲染。装配时选一次，翻动过程中只改姿态。
uniform bool cloth = false;
uniform float angle = 0.0;
uniform bool origami = false;
uniform vec3 left_pin;
uniform vec3 right_pin;
uniform vec3 head_pin;
uniform vec3 spread = vec3(1.0);
uniform float pulse = 0.0;

varying vec2 sheet;
varying vec3 linen;
varying float gilt;
varying float corner;

void vertex() {
	sheet = vec2(UV.x, 310.0 - VERTEX.y);
	linen = COLOR.rgb;
	gilt = 0.0;
	corner = 0.0;
	if (cloth) {
		// 包布亮边随封面绕书脊转动，徽记使用同一份开合角。
		float glint = max(0.0, cos(angle * 2.0 - 0.61 + VERTEX.x * 0.0061));
		float light = 1.0 - 0.21 * sin(angle);
		linen = COLOR.rgb * light + vec3(0.124,0.104,0.059) * glint * glint * glint * UV.x;
	} else if (origami) {
		vec3 pin = UV.x < 0.5 ? left_pin : (UV.x < 1.5 ? right_pin : head_pin);
		float step_up = UV.x < 0.5 ? spread.x : (UV.x < 1.5 ? spread.y : spread.z);
		float close_by = 1.0 - step_up;
		float rest = max(0.0, close_by);
		vec3 p = VERTEX - pin;
		if (abs(UV.y)>2.0) {
			// 先把缎带绕书脊卷进去，两尾的亮线跟着曲面走。
			float spin = close_by * 1.47;
			p.z += abs(p.x)*sin(spin)*0.24;
			p.x *= cos(spin);
			p.y -= 4.4*rest + 1.7*pulse*abs(p.x)/70.0;
		} else {
			float fan = UV.y * (0.77 * close_by - 0.081 * pulse);
			float fold_arc = 1.26 * close_by;
			p.xy = mat2(vec2(cos(fan),sin(fan)),vec2(-sin(fan),cos(fan))) * p.xy;
			// 整组卡纸绕槽口折下，同时末端短折向槽内收拢。
			p.yz *= 0.20+0.80*smoothstep(0.0,0.48,step_up);
			p.yz = mat2(vec2(cos(fold_arc),sin(fold_arc)),vec2(-sin(fold_arc),cos(fold_arc))) * p.yz;
		}
		p.z -= 32.0 * rest * rest * rest * rest * rest;
		VERTEX = pin + p;
		linen = COLOR.rgb * (1.0 - 0.23 * rest) + 0.034 * pulse;
	} else {
		if (COLOR.a>0.12 && COLOR.a<0.82) {
			// 活页下角按对角线卷成圆柱面，露出有厚度的背面。不可翻的一侧不伸出纸角。
			corner = 1.0;
			if (dogear.z<0.002) {
				VERTEX = vec3(0.0);
			} else {
				float d = max(0.0, (sheet.x + sheet.y - dogear.x) * 0.70710678);
				float edge = COLOR.a<0.37 ? 0.68 : 0.0;
				float bend = d * dogear.z / dogear.y;
				float cs = cos(bend);
				float sn = sin(bend);
				float radius = dogear.y / dogear.z;
				float delta = (d - (radius + edge) * sn) * 0.70710678;
				VERTEX.x -= delta;
				VERTEX.y += delta;
				VERTEX.z += (radius + edge) * (1.0 - cs);
				float lining = smoothstep(1.48, 1.68, bend);
				vec3 warm = mix(vec3(1.0,0.834,0.518), petal, 0.23);
				linen *= mix(vec3(1.0), warm, lining);
				linen *= 1.0 - vec3(0.15,0.208,0.27)*sn*sn;
				linen += vec3(0.124,0.092,0.049)*smoothstep(0.4,0.9,lining);
			}
		} else if (pose.x > 0.0) {
			float wave = sin(pose.x);
			float theta = pose.x + (2.0 * UV.y - 1.0) * arc.x * wave;
			float bend = max(0.0, min(arc.y * wave, 0.98 * min(pose.x, 3.14159265 - pose.x) - arc.x * wave));
			// 对从书脊到当前顶点的单位切向量积分，弧长始终等于原来的纸宽。
			float half_arc = bend * UV.x / arc.z;
			float along = half_arc < 0.0001 ? UV.x : UV.x * sin(half_arc) / half_arc;
			float phi = theta - bend + half_arc;
			float slope = phi + half_arc;
			float lip = (1.0 - COLOR.a) * 1.14;
			VERTEX.x = along * cos(phi) + sin(slope) * lip;
			// 先掀起下角时，竖向弧长已有一部分绕到深度方向，收回对应高度以免纸张被拉长。
			float skew = arc.x * wave * along / axis_y.y;
			VERTEX.y = axis_y.x + (VERTEX.y - axis_y.x) * sqrt(max(0.0, 1.0 - skew * skew));
			VERTEX.z += along * sin(phi) + (1.0 - cos(slope)) * lip + 0.72;
			// 柔光从左上落到卷页，背面靠桌面反光，切向附近有一条很淡的纸边光。
			float facing = cos(slope);
			float light = abs(facing) - pose.y * sign(facing) * sin(slope) * 0.36;
			float pearl = 1.0 - abs(facing);
			linen *= 1.0 - wave * (1.0 - min(light, 1.0)) * vec3(0.215, 0.258, 0.27);
			linen += 0.056 * pearl * pearl;
			gilt = wave * (0.3 + 0.7 * pearl);
		} else {
			// 书脊两侧的反光稍有差别，只有靠近装订处的窄条参与，正文保持明亮。
			float valley = smoothstep(0.0, 7.7, sheet.x) * (1.0 - smoothstep(7.7, 40.0, sheet.x));
			linen -= vec3(0.005,0.009,0.012) * pose.y * valley;
			linen *= 1.0 - vec3(0.11, 0.16, 0.19) * (1.0 - abs(pose.z));
		}
	}
}

// 枝梗与四角星用纸面坐标印制，随纸张弯曲，卷边时不需要再取一张图片。
float spark(vec2 p) {
	vec2 d = abs(p);
	float edge = max(d.x, d.y) * 0.34 + min(d.x, d.y);
	return 1.0 - smoothstep(2.0, 2.68, edge);
}

float almond(vec2 p) {
	vec2 q = abs(p);
	float d = q.y + q.x * q.x * 0.068;
	return 1.0 - smoothstep(2.1, 3.0, d);
}

vec3 flourish(vec2 p, vec3 c) {
	vec3 foil = mix(vec3(0.903, 0.672, 0.283), vec3(1.0, 0.878, 0.496), gilt);
	if (p.y < 160.0 && p.x < 484.0) {
		// 两段轻轻下垂的花枝，中间留给丝带和小玩具。
		float s = (p.x - 270.0) / 182.0;
		float v = p.y - (138.8 - 6.6 * s * s);
		float line = (1.0 - smoothstep(0.27, 1.18, abs(v))) * (1.0 - smoothstep(0.85, 1.0, abs(s)));
		float bean = length(vec2(abs(p.x - 270.0) - 142.0, v));
		float seed = 1.0 - smoothstep(1.35, 2.5, bean);
		vec2 stem = vec2(abs(p.x - 270.0) - 101.0, v);
		vec2 right = vec2(abs(stem.x)-8.0, stem.y+3.3);
		vec2 left = vec2(abs(stem.x)-18.7, stem.y-3.1);
		float leaves = max(almond(vec2(right.x, right.y+right.x*0.52)), almond(vec2(left.x, left.y-left.x*0.39)));
		float star = spark(vec2(p.x-270.0, v));
		float dots = 1.0 - smoothstep(1.35, 2.32, length(vec2(abs(p.x-270.0)-13.0, v)));
		c = mix(c, foil, max(line*0.53, max(seed*0.86, max(star*0.9, dots*0.68))));
		c = mix(c, mix(foil, petal, 0.65), leaves*0.51);
	} else if (p.x > 485.0) {
		vec2 d = vec2(p.x - 527.0, abs(p.y - 317.0) - 159.0);
		float trim = abs(p.x - 550.3 - 1.7 * sin(p.y*0.046));
		float thread = (1.0 - smoothstep(0.15, 1.12, trim)) * (1.0 - smoothstep(138.0, 156.0, abs(p.y-317.0)));
		float bead = 1.0 - smoothstep(1.1, 2.2, length(vec2(trim, mod(p.y-18.0, 40.0)-20.0)));
		float hook = abs(length(d) - 23.0);
		float edge = (1.0 - smoothstep(0.15, 1.25, hook)) * smoothstep(-1.5, 0.0, min(d.x,d.y));
		float bright = spark(d * vec2(0.72,0.64));
		float fleck = spark(vec2(abs(d.x)-11.0,d.y+7.0)*1.92);
		vec2 sprig = vec2(abs(d.x)-9.0, d.y-10.0);
		float buds = almond(vec2(sprig.x, sprig.y-sprig.x*0.6));
		c = mix(c, foil, max(max(edge,thread)*0.56, max(bright*0.92, max(fleck*0.74,bead*0.61))));
		c = mix(c, mix(petal, foil, 0.42), buds*0.61);
	}
	return c;
}

void fragment() {
	if (cloth || origami) {
		ALBEDO = OUTPUT_IS_SRGB ? linen : pow(linen,vec3(2.2));
	} else {
		vec3 c = linen;
		if (corner < 0.5 && (sheet.y < 160.0 || sheet.x > 485.0)) {
			c = flourish(sheet, c);
			if (dogear.z > 0.0 && sheet.x > 496.0 && sheet.y > 441.0) {
				float d = (sheet.x + sheet.y - dogear.x) * 0.70710678;
				float occlusion = smoothstep(0.0,12.0,d)*(1.0-smoothstep(13.0,32.0,d));
				c *= 1.0 - occlusion * dogear.z * vec3(0.157,0.242,0.302);
			}
		}
		if (shade.y > 0.0) {
			// 投影随翻页曲线的两个端头移动。远离纸面的边缘比中缝更柔和。
			vec2 ends = mix(limits.xy, limits.zw, UV.y) + shade.zw * (UV.y * (1.0 - UV.y));
			vec2 span = vec2(min(0.0,min(ends.x,ends.y)),max(0.0,max(ends.x,ends.y)));
			float x = pose.y * sheet.x;
			float mask = smoothstep(span.x-shade.x, span.x+shade.x, x)
				* (1.0 - smoothstep(span.y-shade.x, span.y+shade.x, x));
			c *= vec3(1.0) - shade.y * mask * vec3(0.70, 0.94, 1.0);
		}
		// 细小的纸纤维固定在纸面，静止不闪动。
		vec2 cell = fract(floor(sheet * vec2(0.73,1.14)) * vec2(0.1031,0.11369));
		cell += dot(cell, cell.yx + 19.19);
		c += (fract((cell.x+cell.y)*cell.y) - 0.5) * 0.007;
		c = clamp(c, vec3(0.0), vec3(1.0));
		ALBEDO = OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2));
	}
}
