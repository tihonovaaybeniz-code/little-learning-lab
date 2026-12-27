extends RefCounted
## 仅由点按驱动的短动作。每一幕都有自己的支点和节奏，同一零件能继承父关节的位移。
const TIMES := [
	[1.08,1.04,1.22],[1.17,0.98,1.24],[1.06,0.94,1.13],
	[1.25,0.98,1.25],[1.13,1.25,1.31],[1.16,1.21,1.08],
	[1.29,1.14,1.25],[1.21,1.08,0.96],[1.03,1.11,1.32],
	[1.14,1.24,1.06],[1.23,1.18,1.16],[1.26,1.32,1.29]
]

static func _bump(t:float,start:float,end:float) -> float:
	return sin(PI*clampf((t-start)/(end-start),0.0,1.0))

static func _peek(t:float) -> float:
	return smoothstep(0.03,0.34,t)*(1.0-smoothstep(0.68,0.99,t))

static func sample(g:Dictionary,u:float) -> Transform3D:
	if u<=0.0 or u>=1.0:
		return Transform3D.IDENTITY
	var phase:float = g.seed
	var arc := sin(PI*u)
	var beat := sin(TAU*u)*arc
	var flutter := sin(2.0*TAU*u+phase)*arc
	var offset := Vector3.ZERO
	var rot := Vector3.ZERO
	var size := Vector3.ONE
	match g.cue:
		&"petal":
			var open := _bump(u,phase*0.022,0.82+phase*0.022)
			rot.x = -0.41*open
			offset.y = 4.8*open
		&"bloom":
			rot.z = -0.06*beat
		&"heart":
			var double := _bump(u,0.02,0.39)+0.84*_bump(u,0.40,0.89)
			size *= 1.0+0.115*double
			offset.y = 4.0*double
		&"flyout":
			offset = Vector3(6.0*phase,13,2)*arc
			rot.z = -phase*0.28*beat
		&"paw":
			rot.z = (0.69+0.435*sin(2.4*TAU*u))*arc
		&"nod":
			rot.z = 0.115*beat
			rot.x = 0.13*arc
		&"tree":
			rot.z = 0.083*sin(1.73*TAU*u)*arc
		&"apple":
			rot.z = 0.32*flutter
			offset.y = 1.6*flutter
		&"basket":
			offset = Vector3(3.0*beat,5.0*arc,0)
			rot.z = -0.126*beat
		&"toss":
			offset.y = (6.8+phase*1.2)*_bump(u,0.125*phase,0.69+0.125*phase)
			rot.z = 0.128*flutter
		&"sign":
			rot.z = 0.282*flutter
			rot.x = -0.18*arc
		&"flap":
			rot.z = 0.54*arc*(0.86+0.22*sin(TAU*1.5*u))
		&"frosting":
			rot.z = 0.14*sin(1.57*TAU*u)*arc
			offset.y = 3.3*arc
		&"berry":
			rot.z = 0.29*flutter
		&"hare":
			var jump := _bump(u,0.14,0.77)
			var press := _bump(u,0.03,0.22)+_bump(u,0.72,0.93)
			offset.y = 21*jump
			size.y += 0.053*jump-0.094*press
			size.x -= 0.041*jump-0.055*press
			rot.z = 0.063*beat
		&"ear":
			rot.z = phase*0.253*_peek(u)
			rot.x = 0.165*flutter
		&"cloud":
			offset = Vector3(12*beat,19*arc,0)
			rot.z = 0.058*beat
		&"drop":
			var jump := _bump(u,0.13,0.74)
			var squash := _bump(u,0.02,0.19)+_bump(u,0.71,0.96)
			offset.y = 18*jump
			size.y += 0.072*jump-0.18*squash
			size.x += 0.144*squash-0.045*jump
		&"rainbow":
			var t := _bump(u,0.055*phase,0.71+0.055*phase)
			size.y += 0.113*t
			offset.y = 2.3*t
		&"palm":
			rot.x = 0.258*flutter
			rot.z = 0.105*beat
		&"sail":
			offset = Vector3(10.6*beat,2.6*arc+2.3*absf(flutter),0)
			rot.z = -0.124*sin(1.58*TAU*u)*arc
			rot.x = 0.07*beat
		&"flag":
			rot.y = 0.336*flutter
		&"beacon":
			rot.y = 1.63*beat
		&"rain":
			# 三颗水珠从各自的高度落下，缩进水面，再从云底补出下一颗。
			var t := clampf((u-0.085*phase)/0.824,0,1)
			offset.y = -37*pow(t,1.79)*(1.0-smoothstep(0.66,0.77,t))
			offset.x = 5.7*_bump(t,0,0.68)
			size *= 1.0-0.973*_peek(clampf((t-0.415)/0.585,0.0,1.0))
		&"umbrella":
			rot.y = TAU*smoothstep(0.0,1.0,u)
			offset.y = 4.0*arc
		&"ripple":
			var t := _bump(u,0.145*phase,0.69+0.145*phase)
			size.x += t*(0.15+0.24*phase)
			size.z = size.x
			offset.y = 1.4*t
		&"splash":
			offset = Vector3(phase*6.7,15,0)*arc
			rot.z = -0.16*phase*arc
		&"lid":
			rot.x = -1.055*_peek(u)
			offset.y = 3.7*_peek(u)
		&"surprise":
			var peek := _peek(u)
			offset.y = 43*peek
			rot.z = 0.18*flutter
			size *= 1.0+0.15*peek
		&"flame":
			rot.z = 0.34*sin(3.0*TAU*u+phase)*arc
			size.y += 0.24*flutter
			offset.y = 1.7*arc
		&"balloon":
			offset = Vector3(phase*5.2*arc,17.2*arc,0)
			rot.z = -0.056*beat+0.035*flutter
		&"butterfly":
			offset = Vector3(8*beat,18*arc,2*arc)
			rot.z = -0.105*beat
		&"wing":
			rot.y = -phase*(0.50+0.39*sin(2.78*TAU*u))*arc
		&"mirror":
			rot.x = 0.367*beat-0.042*arc
		&"shine":
			offset = Vector3(27,-16,0)*arc
			rot.z = 0.95*beat
		&"smile":
			rot.z = -0.116*arc
			offset.y = 6.7*arc
		&"wink":
			size.y = 1.0-0.91*_bump(u,0.16,0.73)
			rot.z = 0.14*arc
		&"bonnet":
			rot.z = -0.34*arc
			offset.y = 12*arc
		&"scarf":
			rot.z = (0.205*sin(1.75*TAU*u+phase*0.14)+phase*0.06)*arc
			rot.x = 0.097*(1.0+phase)*arc
		&"closet":
			rot.y = phase*1.275*_peek(u)
		&"blocks":
			offset.y = (10.0+phase*2.6)*_bump(u,0.103*phase,0.66+0.103*phase)
			rot.z = 0.071*flutter
		&"door":
			rot.y = -1.16*_peek(u)
		&"ball":
			offset = Vector3(18.6*beat,6.1*arc,0)
			rot.z = -offset.x/44.0
		&"grove":
			rot.z = 0.094*sin(1.45*TAU*u+phase)*arc
		&"shaker":
			rot.z = -phase*(0.105+0.165*sin(2.54*TAU*u+phase*PI*0.5))*arc
			offset.y = 5.4*phase*flutter
		&"drum":
			# 鼓槌绕手柄末端交替落向鼓皮，击打后离开鼓面。
			var tap := _bump(u,0.035+0.201*phase,0.33+0.201*phase)
			tap += _bump(u,0.455+0.201*phase,0.748+0.201*phase)
			rot.z = (1.0 if phase==0.0 else -1.0)*0.316*tap
		&"curtain":
			var open := _peek(u)
			size.x -= 0.65*open
			offset.x = phase*2.0*open
		&"moon":
			rot.x = 0.24*_bump(u,0.11,0.78)
			rot.z = -0.143*beat
			offset.y = -5.6*arc
		&"star":
			rot.z = TAU*smoothstep(0.0,1.0,u)
			offset.y = 10.2*arc
		&"satellite":
			rot.z = -phase*0.87*beat
			offset.y = 12*arc
			offset.x = 4.3*phase*arc
			size *= 1.0+0.23*arc
	var axes:Basis = g.axes
	var local := Basis.from_euler(rot)*Basis.from_scale(size)
	var basis := axes*local*axes.transposed()
	var pivot:Vector3 = g.pivot
	return Transform3D(basis,pivot+axes*offset*float(g.size)-basis*pivot)
