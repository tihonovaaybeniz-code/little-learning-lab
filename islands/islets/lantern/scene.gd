extends "res://islets/lantern/toys.gd"
## 按主题日的固定顺序装配，列号直接对应三门课的进度位。换盏才重做场景，点亮只更新灯光。
const Actions := preload("res://islets/lantern/actions.gd")
const NAMES := [
	["今天认识你","花朵","爱心","小熊"],["果园开张了","苹果树","水果篮","小店"],
	["兔兔的野餐垫","格子野餐布","草莓小蛋糕","白兔"],["找一片彩虹","云朵","水滴","彩虹"],
	["给小船带路","海岛","帆船","灯塔"],["如果明天有雨","雨云","雨伞","小水洼"],
	["生日小剧场","礼物","生日蛋糕","气球"],["镜子里的我","蝴蝶","镜子","笑脸"],
	["热闹的衣橱","帽子","围巾","衣橱"],["把房子建起来","积木","小房子","皮球"],
	["森林演奏会","林木","沙锤","小鼓"],["星星说晚安","窗户","弯月","星星"]
]
# 腰带、地面、瓷边、玻璃底色、木胎。三门学科看见的是同一组工艺品。
const COLORS := [
	[0xcc5275,0x9fd480,0xffbac3,0x96d9dc,0x954332],
	[0x288570,0x9dd761,0xffc969,0x93d5d1,0x99502f],
	[0xc84752,0xa2da79,0xffefa8,0x94d2dc,0xab6031],
	[0x6363c9,0x9adff7,0xe0b9f7,0x72c4ed,0x70455b],
	[0x22649c,0x49c9d6,0xf6de98,0x6bb9ee,0x8c5135],
	[0x266aaa,0x76c9cd,0xb1dded,0x6896d3,0x674b59],
	[0xda486c,0xffb9bc,0xffe6a5,0xea9acc,0x974133],
	[0x9154ac,0xd8bbed,0xfcaccc,0x98bded,0x79405a],
	[0x9e4860,0xffcf8c,0x91dad3,0xafcde8,0x894534],
	[0xd85737,0x9acc75,0xffc861,0x82cbef,0x984c2d],
	[0x20765a,0x76c590,0xf6b95a,0x74c9be,0x804329],
	[0x3d468c,0x6a75bf,0xa39ae9,0x5361a9,0x583858]
]
var theme := -1

func assemble(parent:Node,index:int) -> void:
	prepare()
	theme = index
	pigments = COLORS[index]
	_edge_garden()
	for i in 3:
		slot = i
		hinge(&"seat")
		roots.append(motion)
		_foot(i)
		if theme<6:
			sculpt_garden(theme*3+i)
		else:
			sculpt_playroom((theme-6)*3+i)
		fixed()
	slot = -1
	mount(parent)

func length_of(i:int) -> float:
	return Actions.TIMES[theme][i]

func arrange(turn:float,gears:Vector3,u:Vector3) -> void:
	_base.basis = yaw(turn)
	for i in range(1,groups.size()):
		var joint:Dictionary = groups[i]
		var part:int = joint.slot
		var xf:Transform3D
		if joint.cue==&"seat":
			var pose_y := float(Lens.TURNS[part])+gears[part]
			var k:float = Lens.SCALES[part]
			xf = Transform3D(yaw(pose_y).scaled(Vector3.ONE*k),Lens.ANCHORS[part])
		else:
			xf = _transforms[joint.parent]*Actions.sample(joint,u[part])
		if xf!=_transforms[i]:
			_set_motion(i,xf)

func _foot(i:int) -> void:
	var raised := i==1
	var width := 68.0 if raised else 63.0
	var depth := 55.0 if raised else 51.0
	var height:float = (Lens.ANCHORS[i].y-6.45)/Lens.SCALES[i]
	var top:int = [0xafda74,0xa7dc74,0xa6dc70,0xe3f7ff,0x57dbdc,0x77daed,
		0xffe3ae,0xf6d4f3,0xffe6b1,0xb5dd78,0x99d466,0xa1aaef][theme]
	var band := mix_color(pigments[0],pigments[1],0.58)
	shade(v(3.8,-height,1.6),width+13,depth+14,0.32)
	if raised:
		disk(v(0,-height*0.56),width-3,height*0.53,depth-3,band)
		disk(v(0,-height+2.84),width-1,2.5,depth-1,mix_color(band,IVORY,0.24))
		# 前缘的鎏金铆钉跟随小转盘，作为旋转时的近景参照。
		for j in 9:
			var a := (j-4)*PI/10.0
			bead(v((width-3)*sin(a),-14.6,(depth-3)*cos(a)),2.5,AMBER,BRASS)
	else:
		disk(v(0,-4.72),width-2,4.5,depth-2,band)
	disk(v(0,-4.07),width,2.65,depth,IVORY,Basis.IDENTITY,OPAL)
	disk(v(0,-1.7),width-2,2,depth-2,top,Basis.IDENTITY,WATER if theme in [4,5] else 0.28)
	shade(v(0,0.64,2),width*0.81,depth*0.77,0.28)

func _edge_garden() -> void:
	# 不占据三个课程机关的位置。小景分布在转台前后，转到背面还能找到新的种子和贝壳。
	for s in [-1,1]:
		for j in 3:
			var p:Vector3 = [v(s*62,6.4,151),v(s*134,6.4,-99),v(s*114,6.4,126)][j]
			var k := 1.0-j*0.081
			begin(p,yaw(-s*0.39+0.79*j),k)
			match theme:
				0,1,2,10:
					leaf_pair(v(0,0),15,JADE)
					if j==1:
						flower(v(0,15,4),9.6,IVORY,tilt(-0.27),GOLD)
					else:
						bead(v(0,4.6,3),4.7,ROSE if j==0 else LEMON)
				3,5:
					for i in 3:
						var r := 8.3 if i==1 else 5.1
						bead(v(9.3*(i-1),r-1,1),r,IVORY if j%2==1 else 0xc6f8ff,0.78)
				4:
					for i in 4:
						var a := (i-1.5)*0.42
						egg(v(6*sin(a),5+3*cos(a)),3.9,8.6,3.4,PEACH if i%2 else IVORY,roll(-a))
					bead(v(0,3.9,4.5),4.6,IVORY,0.8)
				6,7,8:
					egg(v(0,7.2),11.5,7.5,7.6,BLUSH if j%2 else LILAC,roll(0.28),0.73)
					for d in [-1,1]:
						cone(v(13*d,7.1+4*d),5.7,6,5.7,LEMON if j%2 else IVORY,roll(PI*0.5*d+0.28))
				9:
					for i in 2:
						box(v(i*9.2,3+i*2),6.3,4+i,4.6,IVORY if i==0 else GOLD,yaw(i*0.11))
				11:
					star(v(0,9),12,LEMON if j%2 else IVORY,tilt(-0.41),STARRY)
					bead(v(13,4.1,3),4.5,SKY)
			end()
	# 中央的星形旋钮属于整灯。独立于三座转盘，即使全未点亮也有一颗小星可点。
	disk(v(0,10,102),34,5,28,pigments[0])
	disk(v(0,15,102),31,4.2,26,AMBER,Basis.IDENTITY,BRASS)
	disk(v(0,18,102),28,3.5,24,pigments[2])
	star(v(0,30,104),24.5,GOLD,tilt(-0.71),BRASS)
	star(v(0,32.6,108),18.7,LEMON,tilt(-0.71),STARRY)
	for j in 5:
		var x := (j-2)*17.8
		bead(v(x,7.65,177-0.0036*x*x),3.2 if j%2==0 else 2.6,IVORY,0.69)
