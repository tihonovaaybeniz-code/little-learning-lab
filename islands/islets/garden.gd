extends "res://islets/pottery.gd"
## 每座空岛都有奶油夹心、沿弧线铺开的陶瓷小道和六盏收藏灯。
## 彩虹画室取偏暖色，数学取晴朗的冷暖对比，英语小镇取果酱色。
const APRICOT := 0xffac67
const PLUM := 0x8b548e
const LAGOON := 0x42cbd2
const BERRY := 0xdc4a66
const TURF := {
	"meadow":[0x98d56b,0x54b97c,0x2f997d],
	"spring":[0xb4da65,0x70bf55,0x3ba26d],
	"pine":[0x69c99d,0x3db49d,0x317d7a],
	"ocean":[0x66d6db,0x3eafd7,0x397fb5],
	"dusk":[0x9386db,0x7668bc,0x505799],
	"ice":[0xc3edf4,0x7cd8e8,0x599ed0],
	"honey":[0xffcc83,0xfa9860,0xce7364],
	"candy":[0xf6add1,0xe77799,0xb55c94],
	"sky":[0x93d4fa,0x709bea,0x7376cd],
	"sand":[0xffdc92,0x80d8c4,0x32afc6]
}
var soil := 0
var peel := 0
var binding := 0
var accent := 0
var second := 0
var done := 0
var sprouting := 0
var night := false
var shore := false
var snow := false

func deck(ground:String, c:int, d:int, finished:int) -> void:
	soil = TURF[ground][0]
	peel = TURF[ground][1]
	binding = TURF[ground][2]
	accent = c
	second = d
	done = finished
	night = ground=="dusk"
	shore = ground in ["ocean","sand"]
	snow = ground=="ice"
	var p := at(640,383)
	# 每一层在 y 方向错开，低层略收口，避免包边和岛面共面闪烁。
	var ground_finish := 0.02 if ground=="ocean" else (0.065 if night else 0.0)
	_put(Mold.TRAY,p-Vector3.UP*16,Vector3(516,16,302),soil,Basis.IDENTITY,ground_finish)
	_put(Mold.TRAY,p-Vector3.UP*31,Vector3(509,14,297),binding)
	_put(Mold.TRAY,p-Vector3.UP*47,Vector3(500,13,293),CREAM)
	_put(Mold.TRAY,p-Vector3.UP*60,Vector3(481,22,277),peel)
	_put(Mold.TRAY,p-Vector3.UP*77,Vector3(448,17,255),binding)
	# 亮边沿着软陶切面转弯，朝前的六颗宝石与关卡一一对应。
	for i in 28:
		var angle := PI * (i+0.5)/28
		var arc := _edge(angle,Mold.TRAY)
		var track := p+Vector3(arc.x*490,-48,arc.y*290)
		egg(track,15.0,10.5+3.4*sin(i*2.7),12.0,CREAM)
	for i in 6:
		var x := float(i)-2.5
		var phi := acos(signf(-x)*pow(absf(x)*0.1175,1.0/0.786))
		var arc := _edge(phi,Mold.TRAY)
		var lamp := at(640+arc.x*476,613.0-0.78*x*x,-73)
		var lit := (finished&(1<<i))!=0
		egg(lamp,19.0,15.0,12.0,binding)
		egg(lamp+VIEW*4.0,16,12.5,10,CREAM if lit else peel)
		if (sprouting&(1<<i))!=0:
			moving(Motion.SPROUT,lamp+VIEW*17.0,0.12+i*0.052)
		star(lamp+VIEW*17.0,11.5,LEMON if lit else binding, FACE,1.0 if lit else 0.3)
		fixed()
	_path()
	for i in 6:
		_stone(i)

func _path() -> void:
	# 路面由反光的小瓷片组成。用弧长估计两侧留空，不把碎片塞到徽章文字后。
	const BENDS := [Vector2(-2,-48),Vector2(8,48),Vector2(145,5),Vector2(-6,83),Vector2(12,66)]
	for i in 5:
		var a:Vector2 = PINS[i]
		var b:Vector2 = PINS[i+1]
		var mid:Vector2 = (a+b)*0.5 + BENDS[i]
		var lit := (done & (1<<i))!=0
		var n := 11 if i!=2 else 12
		for j in range(2,n-1):
			var u := j/float(n)
			var loc := a.bezier_interpolate(a.lerp(mid,0.6667), b.lerp(mid,0.6667),b,u)
			var dir := a.lerp(mid,u).direction_to(mid.lerp(b,u))
			if (loc-a).length()<67 or (loc-b).length()<64:
				continue
			var ground := at(loc.x,loc.y+8.0)
			var turn := yaw(-atan2(dir.y/0.6,dir.x))
			var width := 11.0 if i==2 else 10.5
			shade(ground+Vector3(2,0.35,1),17,20,0.24)
			box(ground+Vector3.UP*2.3,width,2.6,15.0, GOLD if lit else CREAM,turn)
			if j==n/2:
				bead(ground+Vector3.UP*5.0,3.8, HONEY if lit else accent)

func _stone(i:int) -> void:
	var ref:Vector2 = PINS[i]
	var front := i<3
	var halo := 1.0 if front else 0.96
	var pt := at(ref.x,ref.y,14.0)
	var picked := (done & (1<<i))!=0
	var tone := accent if i%2==0 else second
	shade(Vector3(pt.x+2,0.5,pt.z),84*halo,65*halo,0.36)
	moving(Motion.PIN,pt,i)
	disk(pt+Vector3.DOWN*6.5,72*halo,7.2,61*halo,binding)
	disk(pt,73*halo,6.8,60*halo,GOLD if picked else CREAM)
	disk(pt+Vector3.UP*5.8,66*halo,4.8,54*halo,HONEY if picked else tone)
	disk(pt+Vector3.UP*10.0,60*halo,2.3,49*halo,LEMON if picked else mix_color(tone,MILK,0.25))
	if picked:
		# 通关宝石在标牌外沿发光，主界面仍可独立处理数字、锁与当前推荐关。
		for sign_x in [-1.0,1.0]:
			var cap := pt+Vector3(55.5*sign_x,20.0,-10.0)
			star(cap+VIEW*2.7,13,LEMON,FACE*roll(sign_x*-0.13),1.0)
	else:
		for s in [-1,1]:
			bead(pt+Vector3(55*s,12.5,-12),5.1,MILK)
	fixed()

func tuft(p:Vector3, s:float, c:int, seed:=0.0) -> void:
	shade(p+Vector3(2,0.38,0),17*s,10*s,0.26)
	for i in 3:
		var a := (i-1)*0.68+0.16*sin(seed)
		var k := 1.0 if i==1 else 0.78
		egg(p+Vector3(10*sin(a)*s,7*k*s,2.0*i),4.8*s,12*k*s,3.8*s,
				mix_color(c,LEMON,0.115*i),roll(-a))

func flower(p:Vector3, r:float, col:int, face:=FACE, heart:=GOLD) -> void:
	for i in 5:
		var b := face*roll(i*TAU/5)
		egg(p+b.y*r*0.58,r*0.338,r*0.50,r*0.234,col,b)
	egg(p+face.z*r*0.136,r*0.388,r*0.388,r*0.29,heart,face)

func merry(p:Vector3, w:float, shape:=0) -> void:
	# 一对闪光豆眼和两枚手绘腮红，在小尺寸也能识别，不用字体贴图。
	for s in [-1.0,1.0]:
		var eye := p+Vector3(w*s,0,0)
		egg(eye,w*0.236,w*0.302,w*0.197,DARK)
		bead(eye+Vector3(-0.067,0.072,0.162)*w,0.077*w,MILK,1.0)
		egg(eye+Vector3(0.23*s,-0.40,0)*w,0.27*w,0.135*w,0.09*w,PINK)
	if shape==1:
		egg(p-Vector3.UP*w*0.20,w*0.17,w*0.23,w*0.112,DARK)
	else:
		for s in [-1.0,1.0]:
			egg(p+Vector3(w*0.134*s,w*-0.26,0),w*0.18,w*0.078,w*0.105,DARK,roll(s*0.42))

func apple(p:Vector3, r:float, c:int) -> void:
	egg(p+Vector3(-0.236,0.0,0.0)*r,r*0.78,r*0.945,r*0.92,c,roll(0.19))
	egg(p+Vector3(0.236,0.0,0.0)*r,r*0.78,r*0.945,r*0.92,c,roll(-0.19))
	rod(p+Vector3.UP*r*0.68,p+Vector3(0.128,1.26,0)*r,0.083*r,BROWN)
	egg(p+Vector3(-0.29,1.12,0)*r,0.46*r,0.169*r,0.192*r,LEAF,roll(-0.36))
	egg(p+Vector3(-0.606,0.41,0.689)*r,r*0.10,r*0.177,r*0.084,CREAM,roll(-0.45),1.0)

func cloud(p:Vector3, k:=1.0, c:=MILK) -> void:
	egg(p,38*k,11*k,13*k,c)
	egg(p+Vector3(-17,6,1)*k,17*k,15*k,14*k,c)
	egg(p+Vector3(3,11,-4)*k,19*k,19*k,16*k,c)
	egg(p+Vector3(23,4,0)*k,13.5*k,12*k,11*k,c)

func tree(p:Vector3,s:float,kind:String,c:int) -> void:
	shade(p+Vector3(7,0.46,0),39*s,26*s,0.33)
	begin(p,Basis.IDENTITY,s)
	disk(Vector3(0,22,0),6.3,24,6.3,BROWN)
	match kind:
		"fir":
			for i in 3:
				var w := 29.0-5*i
				cone(Vector3(0,39+i*18,0),w,21-i,w,mix_color(c,LEMON,i*0.115))
				if snow:
					cone(Vector3(0,46+i*18,0),w*0.83,17-i,w*0.83,MILK)
		"palm":
			for i in 6:
				var b := yaw(i*TAU/6)
				egg(Vector3(0,55,0)+b.x*17.5,25,5.8,9.5,mix_color(c,LEMON,(i%2)*0.29),b*roll(-0.24))
			for sgn in [-1,1]:
				bead(Vector3(sgn*7,45,7),8.5,TOAST)
		"sprout":
			egg(Vector3(0,56,0),23,42,20,c)
			egg(Vector3(11,39,10),16,23,13,mix_color(c,MILK,0.15),roll(-0.36))
		_:
			egg(Vector3(0,63,0),30,32,28,c)
			egg(Vector3(-16,51,3),24,23,26,mix_color(c,LEMON,0.2))
			egg(Vector3(16,53,5),22,24,23,mix_color(c,LIME,0.37))
			if kind=="fruit":
				for q in [Vector3(5,77,25),Vector3(-20,59,25),Vector3(22,49,24)]:
					apple(q,7.8,CORAL)
			elif kind=="bloom":
				for q in [Vector3(0,75,24),Vector3(-18,49,26)]:
					flower(q,10.0,MILK)
	egg(Vector3(-9,11,3),10,5,4.5,LEAF,roll(-0.33))
	end()

func buoy(p:Vector3, s:float, c:int, seed:float) -> void:
	moving(Motion.BALLOON,p,seed,1.16)
	begin(p,FACE,s)
	egg(Vector3(0,24,0),30,36,29,c)
	for sign_x in [-1.0,1.0]:
		egg(Vector3(sign_x*13,23,10),15.8,32.0,20,mix_color(c,MILK,0.49))
		rod(Vector3(sign_x*11,-5,1),Vector3(sign_x*7,-24,0),1.7,TOAST)
	egg(Vector3(0,24,14),12.8,33,18,c)
	box(Vector3(0,-28,0),11,8.0,10.0,TOAST)
	box(Vector3(0,-22,0),12.4,3.4,11.3,LEMON)
	star(Vector3(0,22,33),10,MILK,Basis.IDENTITY)
	end()
	fixed()
