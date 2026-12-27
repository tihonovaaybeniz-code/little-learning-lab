extends "res://english/outing/cast.gd"
## 小铺、花园和衣橱。局部造型的几何中心与单词触区共用同一个原点。
const PANTRY:=["banana","pear","orange","grapes","egg","icecream","cup_milk","cup_juice","cup_water","water"]
const NATURE:=["cloud","mist","rain","snow","rainbow","sun","moon","drop","tree","flower","leaf","vine",
	"green_flower","pink_flower","purple_flower","log","lily","pond","rock","nest","mushroom","shell",
	"blue_shell","pink_shell","yellow_shell"]
const GEAR:=["red_scarf","scarf","boots","shirt","socks","cap","flag","yoyo","violin","xray"]
const HOME_ART:=["apple","bread","strawberry","milk","juice","cup","plate","clock","can","star","cake","drum",
	"coat","hat","shoes","umbrella","pillow","book","blanket","bell"]
const HUES:={"red":0xe2353c,"blue":0x2672e8,"green":0x55bf54,"yellow":0xffcd21,"white":0xfffaf0,
	"pink":0xff77bb,"purple":0x9b55cd}

func pantry(key:String) -> void:
	match key:
		"banana":
			# 用一串相交的弧段刻出弯香蕉，青梗与果脐有明确的方向。
			for i in 12:
				var u:=i/11.0
				var p:=v(-36+80*u,-14+107*(u-0.45)*(u-0.45))
				var r:=6+9*sin(PI*u)
				egg(p,12,r,r,LEMON_DROP,roll(atan(2.68*(u-0.45))))
			for j in 3:egg(v(-19+j*12,-15,14),2.2,1.3,1.1,GOLD)
			rod(v(43,18),v(43,33),5.3,MARSH,true)
			egg(v(42,35),6,2,6,CARAMEL)
			bead(v(-44,13),4.3,HAZEL)
		"pear":
			egg(v(0,-12),29,26,25,0x99cc39)
			egg(v(1,7),20,25,19,0x99cc39)
			rod(v(0,28),v(6,43),3.3,BROWN,true)
			egg(v(17,39),16,6.4,6,LEAF,roll(0.37))
			egg(v(-14,-5,20),4.5,9,3.6,0xdbef93,roll(-0.26))
			for i in 4:bead(v(6+6*(i%2),-10-8*floor(i/2.0),22),1.4,0x789c37)
		"orange":
			bead(v(0,-4),33,0xff8c16)
			rod(v(0,27),v(0,35),3,BROWN,true)
			egg(v(12,34),16,6,8,LEAF,roll(-0.13))
			egg(v(-15,7,26),4.8,9,3.1,0xffdd8a,roll(-.45))
			for i in 5:bead(v(6+i%3*6,-9-7*floor(i/3.0),30-i%3*1.7),1.9,HONEY)
		"grapes":
			for row in 4:
				for col in 4-row:
					var x:=17.0*(col+(row-3)*0.5)
					bead(v(x,14-15*row,-5),12.3,VIOLET)
			for row in 3:
				for col in 3-row:
					var p:=v(20*(col+(row-2)*0.5),10-16*row,11)
					bead(p,12.7,LILAC if col==0 else VIOLET)
					bead(p+v(-3,4,10),2.9,LAVENDER)
			rod(v(0,18),v(-6,40),3.2,BROWN,true)
			egg(v(10,32),19,9,11,LEAF,roll(0.21))
		"egg":
			disk(v(0,-31),24,5,20,LAPIS)
			disk(v(0,-24),13,8,12,SKY)
			egg(v(0,-9),29,12,27,LAPIS)
			egg(v(0,9),23,31,22,GLAZE)
			egg(v(0,20),20,23,19,GLAZE)
			heart(v(0,-8,26),8,MERINGUE)
		"icecream":
			cone(v(0,-15),22,32,21,BISCUIT,roll(PI))
			disk(v(0,12),24,5.4,23,TOAST)
			for i in 3:disk(v(0,-3-10*i),17-3*i,1.7,17-3*i,0xf8c783)
			bead(v(0,23),26,CANDY)
			for i in 6:
				var orient:=yaw(i*TAU/6)
				bead(v(0,12)+orient.z*20,8,CANDY)
			for i in 5:
				egg(v(-14+7*i,26+6*(i%2),22.5-abs(i-2)*1.8),3.5,1.55,2.6,LEMON if i%2 else CREAM,roll(0.6))
			bead(v(-5,47),8,RUBY)
		"water":
			disk(v(0,-9),23,27,21,0x6ec9fc)
			egg(v(0,14),23,14,21,0x91dbff)
			disk(v(0,29),12,9,13,0xbdeaff)
			disk(v(0,38),14,5,14,LAPIS)
			disk(v(0,-8),24,12,22,GLAZE)
			egg(v(0,-11,22),6,6,3,LAPIS)
			cone(v(0,-4,22),6,7,3,LAPIS)
			egg(v(-12,13,17),3.2,7,2,MILK)
		_:
			var fluid:=key.get_slice("_",1)
			model.liquid=fluid
			accessory("cup")
			model.liquid=""
			var tint:int={"milk":GLAZE,"juice":0xffac23,"water":0x65cdff}[fluid]
			disk(v(-4,27),24,2.7,24,tint)
			rod(v(8,24),v(12,40),3.6,LAPIS if fluid=="milk" else CORAL,true)
			rod(v(12,40),v(22,44),3.6,LAPIS if fluid=="milk" else CORAL,true)

func nature(key:String,show_pearl:bool=false) -> void:
	match key:
		"cloud":
			cloud(v(0,-6),1.23,0xbdcce8)
			merry(v(0,-3,15),11)
		"mist":
			for i in 3:
				var base:=v(-31+(i%2)*12,22-i*18,i*2)
				rod(base,base+v(58+i*3,0),6,0xdad7f8 if i==1 else IVORY,true)
			cloud(v(0,-17,-13),0.92,0xa8bad7)
		"rain":
			cloud(v(0,12),1.08,0x9ebae8)
			for i in 3:
				var p:=v(-20+20*i,-18-9*(i%2))
				clip("raindrop",p,i)
				begin(p,roll(-0.13),0.30)
				_droplet()
				end()
				fixed()
		"snow":
			begin(v(0,-43),Basis.IDENTITY,0.74)
			snowflake()
			end()
		"rainbow":
			begin(v(0,-39),Basis.IDENTITY,0.64)
			rainbow()
			end()
		"sun":
			for j in 10:
				var b:=roll(j*TAU/10.0)
				egg(b.y*39,6.3,11,6.3,GOLD,b)
			bead(v(0,0),30,LEMON_DROP,0.85)
			merry(v(0,4,29),11)
		"moon":little_friend("moon")
		"drop":_droplet()
		"tree":
			tree(v(0,-49),0.97,"leaf",0x64c75d)
			for j in 3:bead(v(19*(j-1),7+12*(j%2),23),5.8,0xff7757)
		"flower","green_flower","pink_flower","purple_flower":
			var tint:int=HUES.get(key.get_slice("_",0),0xffbc40)
			rod(v(0,-40),v(0,13),4,LEAF,true)
			for s in [-1,1]:
				egg(v(15*s,-22+4*s),18,7,6.4,JADE,roll(0.52*s))
				egg(v(16*s,-19+4*s,4),12,1.1,1.2,MARSH,roll(0.52*s))
			flower(v(0,12),33,tint,Basis.IDENTITY,0xffdb68)
			bead(v(-4,17,11),3.1,IVORY)
			disk(v(0,-42),20,4.7,15,LEAF)
		"leaf":
			egg(v(0,3),21,39,13,LEAF,roll(-0.64))
			begin(Vector3.ZERO,roll(-0.64))
			rod(v(0,-48,10),v(0,31,12),2.3,MARSH,true)
			for i in 3:
				for side in [-1,1]:
					rod(v(0,-18+i*12,13),v(13*side,-7+i*12,10),1.5,MARSH,true)
			end()
		"vine":
			for i in 7:
				var p:=v(12*sin(i),i*12-39)
				rod(p,v(12*sin(i+1),i*12-27),3,0x43984b,true)
				var side:=1 if i%2 else -1
				egg(p+v(side*13,4),17,7.7,8,LEAF if i%2 else MARSH,roll(side*0.61))
			flower(v(0,5,14),12.4,SHELL,Basis.IDENTITY)
		"log":
			var angle:=yaw(-0.49)*roll(PI/2)
			disk(v(0,-5),24,40,24,BROWN,angle)
			for j in 5:
				var p:=angle*v(0,0,21).rotated(Vector3.UP,j*TAU/5.0)
				rod(p+angle.y*36-v(0,5),p-angle.y*36-v(0,5),3.6,TOAST if j%2 else CARAMEL,true)
			for j in 4:disk(v(0,-5)-angle.y*(40+j),23-j*5,1.7,23-j*5,BISCUIT if j%2 else MERINGUE,angle)
			rod(v(-17,7),v(-22,27),7,BROWN,true)
			egg(v(-13,28),13,6,9,LEAF,roll(0.27))
		"lily","pond":
			if key=="lily":
				disk(v(0,-13),45,5,42,LEAF)
				for j in 7:
					var p:=yaw(j*TAU/7.0)
					rod(v(0,-8),v(0,-7)+p.z*33,1.3,MARSH)
				flower(v(-25,0,9),16,CANDY,tilt(-0.93))
			else:
				disk(v(0,-14),48,8,43,0x209fc9)
				disk(v(0,-8),46,3,40,SKY)
				for i in 9:
					var p:=yaw(i*TAU/9.0).z*42
					egg(p-v(0,9),9,7,10,0xa3b9ad if i%2 else 0xd7d5ba)
				for s in [-1,1]:egg(v(26*s,-1,-23),12,2,8,LEAF)
		"rock":
			egg(v(-6,-4),37,25,26,0x7e90ab,roll(0.16))
			egg(v(23,-14,13),19,15,13,0x9eabbc)
			egg(v(-12,14,2),25,10,19,0x90bf62,roll(0.15))
			for i in 3:bead(v(-25+i*16,-8+5*i,19),4.3,0xbaccd3)
		"nest":
			egg(v(0,-18),39,17,31,0xb86438)
			disk(v(0,-6),35,4,26,0x7e442c)
			for i in 10:
				var b:=yaw(TAU*i/10.0)
				egg(v(0,-5)+b.z*31,18,6,6.5,BISCUIT if i%2 else TOAST,b*roll(0.15))
			for s in [-1,1]:egg(v(27*s,-16,18),11,4.9,6,LEAF,roll(s*0.4))
		"mushroom":
			begin(v(0,-48),Basis.IDENTITY,0.79)
			mushroom()
			end()
		_:_shell_piece(HUES.get(key.get_slice("_",0),0xff9463),show_pearl)

func _droplet() -> void:
	bead(v(0,-9),24,SKY,0.85)
	cone(v(0,13),23,27,23,0x6cccff)
	egg(v(-11,1,20),4.3,8,3,IVORY,roll(-0.34),1)
	bead(v(6,-20,18),3,0xcaf8ff,1)

func _shell_piece(tint:int,pearl:bool) -> void:
	for i in 7:
		var a:float=(i-3)*0.33
		egg(v(-27*sin(a),-26+30*cos(a),-2*abs(i-3)),10,34,11,tint if i%2 else mix_color(tint,GLAZE,0.27),roll(a))
	egg(v(0,-27,9),33,10,24,tint)
	egg(v(0,-23,15),29,6,22,CREAM)
	if pearl:
		bead(v(0,-5,21),18,GLAZE,0.94)
		bead(v(-5,1,36),3.7,0xffffff,1)
		star(v(23,20),11.6,LEMON,Basis.IDENTITY,1)

func gear(key:String) -> void:
	match key:
		"scarf","red_scarf":
			var c:=RUBY if key=="red_scarf" else JADE
			hoop(v(-7,16),31,18,c,tilt(1.0))
			egg(v(-7,8,8),33,10,17,c)
			box(v(15,-11,19),11,25,6,c,roll(0.28))
			box(v(20,-29,21),11.3,4,6.5,CREAM,roll(0.28))
			for i in 4:rod(v(12+i*5,-31,23),v(14+i*5,-39+i,23),2.1,c,true)
		"boots","socks":
			for s in [-1,1]:
				var p:=v(21*s,-6,-s*3)
				var c:=LAPIS if key=="boots" else CANDY
				begin(p,yaw(0.24*s))
				egg(v(0,-16,8),17,14,23,c)
				disk(v(0,-27,9),18,4,23,LEMON if key=="boots" else 0xcc5992)
				disk(v(0,4),14,22,15,c)
				disk(v(0,24),16,5,17,MILK)
				disk(v(0,29),12,1.6,13,COCOA)
				if key=="socks":
					for i in 3:disk(v(0,2+i*7),14.5,1.8,15.6,GLAZE)
				else:star(v(0,8,15),8,GOLD,Basis.IDENTITY)
				end()
		"shirt":
			box(v(0,-3),28,32,16,LEMON)
			for s in [-1,1]:
				box(v(30*s,14),15,16,14,LEMON,roll(s*0.61))
				box(v(40*s,5),12,4,15,IVORY,roll(s*0.61))
			disk(v(0,29),14,4,12,GLAZE)
			heart(v(0,2,16),11,CORAL)
		"cap":
			egg(v(0,-7),45,10,28,LAPIS)
			egg(v(0,4),32,27,27,0x438ef4)
			disk(v(0,-2),33,5.4,28,SKY)
			star(v(10,1,28),8,LEMON,Basis.IDENTITY)
		"flag":
			rod(v(-22,-42),v(-22,41),4,TOAST,true)
			disk(v(-22,-42),18,4,17,HAZEL)
			bead(v(-22,43),6.2,GOLD)
			clip("banner",v(-21,15))
			for j in 5:
				box(v(-15+11*j,18+3*sin(j),5*sin(1.4*j)),6.8,20-2.8*j,4,CORAL)
			star(v(-4,19,6),10,LEMON,Basis.IDENTITY)
			fixed()
		"yoyo":
			rod(v(0,34),v(-5,-9),1.8,HAZEL)
			hoop(v(0,38),7,7,BROWN,Basis.IDENTITY)
			clip("string",v(0,-11))
			for s in [-1,1]:coin(v(-5,-11,s*9),26,5,CORAL,yaw(-0.18))
			coin(v(-5,-11,16),20,4,LEMON)
			star(v(-5,-11,21),14,SKY,Basis.IDENTITY)
			fixed()
		"violin":_fiddle()
		"xray":
			box(Vector3.ZERO,31,39,5,0x4e6aa5)
			box(v(0,0,4),28,36,3,0x253c5a)
			rod(v(-9,-16,7),v(9,16,7),6,PORCELAIN,true)
			for s in [-1,1]:
				for side in [-1,1]:bead(v(10*s+side*5,18*s-side*2,8),6.1,IVORY)
			star(v(-17,21,7),6,SKY,Basis.IDENTITY)

func _fiddle() -> void:
	begin(v(-6,2),roll(-0.31))
	egg(v(0,-23),21,18,10,0xbd602f)
	egg(v(0,-2),17,13,10,BROWN)
	egg(v(0,-15,1),14,16,9,TOAST)
	box(v(0,18,3),4.8,22,5,COCOA)
	bead(v(0,42,4),6,TOAST)
	box(v(0,-20,12),8,2.3,3,IVORY)
	for j in 3:
		rod(v((j-1)*2.7,-28,13),v((j-1)*2.7,35,9),0.84,CREAM)
		bead(v((1 if j%2 else -1)*6,26+5*j),3.1,DARK)
	for s in [-1,1]:egg(v(12*s,-13,8.6),1.5,6,1.7,DARK,roll(s*0.28))
	end()
	clip("fiddle_bow",v(22,-10,17))
	rod(v(4,-38,20),v(39,33,18),2.4,COCOA,true)
	rod(v(1,-32,20),v(34,35,18),1.3,MERINGUE)
	fixed()
