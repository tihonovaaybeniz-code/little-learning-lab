extends "res://english/outing/objects.gd"
## 旋转街区是一只真正的立体八音盒，四间小店朝向四条街，同一栋楼从背面也有窗和店招。
const Orbit:=preload("res://english/outing/orbit.gd")
const Tales:=preload("res://english/outing/lines.gd")
# 地表、屋顶、辅色、屋顶地标和边缘风景。边缘只放小景，保留三处触碰目标的间距。
const DISTRICTS:=[
	["meadow",0xf36d59,0x58c5b5,"clock","orchard"],
	["spring",0xdc5552,0x4ea486,"farm","orchard"],
	["honey",0xf66858,0x8dc248,"shop","fruit"],
	["candy",0xe06091,0x61c397,"mill","flowers"],
	["sky",0xe16584,0x7c7ee2,"roundabout","ribbons"],
	["meadow",0xf38c45,0xe35974,"picnic","fruit"],
	["pine",0x409ed2,0xff9f24,"machine","gears"],
	["ice",0x697adc,0xf37785,"snow","fir"],
	["sky",0x498ac9,0xffb134,"weather","clouds"],
	["spring",0xeb7496,0x779f3e,"bloom","flowers"],
	["sand",0xed7451,0x42a5c6,"beacon","palm"],
	["ocean",0xde515c,0x4e82bd,"station","ribbons"],
	["honey",0xd9574e,0x52b3a2,"home","orchard"],
	["candy",0xbb6aac,0xff926a,"heart","flowers"],
	["meadow",0x3b9baf,0xff9b4b,"race","ribbons"],
	["pine",0x4cb677,0xe99857,"forest","orchard"],
	["sand",0x3587c6,0xf58b50,"sail","palm"],
	["dusk",0x8173d1,0xffbc52,"astral","stars"]
]
const STREETS:=[0xf26469,0x249f9b,0xf5a436,0x8f69d1]
var environment:=""
var landmark:=""

func colors_for(i:int) -> void:
	var setting:Array=DISTRICTS[i]
	var base_palette:Array=TURF[setting[0]]
	soil=base_palette[0]
	peel=base_palette[1]
	binding=base_palette[2]
	accent=setting[1]
	second=setting[2]
	landmark=setting[3]
	environment=setting[4]
	shore=setting[0] in ["sand","ocean"]
	night=setting[0]=="dusk"
	snow=setting[0]=="ice"

func town() -> void:
	_top()
	_avenues()
	_building()
	_park()
	_fence()

func _top() -> void:
	# 圆角夹心底座、缎带腰线、黄铜小铆钉。地表与四面街道共用世界坐标。
	_put(Mold.TRAY,v(0,-39),Vector3(422,19,422),binding)
	_put(Mold.TRAY,v(0,-25),Vector3(432,11,432),CREAM)
	_put(Mold.TRAY,v(0,-14),Vector3(438,12,438),peel)
	_put(Mold.TRAY,v(0,-4),Vector3(433,10,433),soil,Basis.IDENTITY,0.07 if night else 0.02 if shore else 0.0)
	for i in 32:
		var angle:=i*TAU/32.0
		var x:=cos(angle)
		var z:=sin(angle)
		var local:=v(signf(x)*pow(absf(x),0.786)*425,-35,signf(z)*pow(absf(z),0.786)*425)
		bead(local,6.1,LEMON if i%2 else GOLD)
	for i in 4:
		var b:=yaw(i*Orbit.STEP)
		var p:=b.z*425-v(0,30)
		begin(p,b)
		coin(Vector3.ZERO,19,6,MERINGUE)
		emblem(i,v(0,0,6),13,STREETS[i])
		end()

func _avenues() -> void:
	disk(v(0,6),235,3,235,mix_color(soil,peel,0.25))
	disk(v(0,8),194,3,194,mix_color(soil,IVORY,0.40))
	for i in 4:
		begin(Vector3.ZERO,yaw(i*Orbit.STEP))
		var marker:int=STREETS[i]
		# 从店门到青石台的三段踏步和沿街脚印，方向由四种实体花纹的招牌对应。
		for row in 3:
			box(v(0,12+1.8*(2-row),125+25*row),46-row*5,5,14,CREAM if row%2 else MERINGUE)
		for s in [-1,1]:
			for j in 5:
				var p:=v((51+j*26)*s,9.8,184+j*22)
				egg(p,14,3.5,10,mix_color(CREAM,marker,(j%2)*0.2),yaw(0.32*s))
			for j in 4:
				var p:=v((48+j*26)*s,7.8,342+j*6)
				egg(p,11,2.2,7.5,mix_color(soil,CREAM,0.5))
		end()

func emblem(n:int,p:Vector3,r:float,tint:int) -> void:
	match n:
		0:heart(p,r,tint)
		1:flower(p,r,tint,Basis.IDENTITY,LEMON)
		2:star(p,r,tint,Basis.IDENTITY)
		3:
			# 菱形旗。轮廓与前三枚不同，关闭颜色提示也能认出。
			box(p,r*0.62,r*0.62,r*0.17,tint,roll(PI/4))
			box(p+v(0,0,0.17*r),r*0.32,r*0.32,r*0.12,LEMON,roll(PI/4))

func _building() -> void:
	shade(v(0,11.5),180,174,0.35)
	disk(v(0,20),133,12,133,HAZEL)
	disk(v(0,27),128,9,128,MERINGUE)
	disk(v(0,78),110,54,110,mix_color(CREAM,second,0.16))
	disk(v(0,119),122,9,122,mix_color(accent,BROWN,0.24))
	disk(v(0,127),127,7,127,accent)
	disk(v(0,134),118,5,118,MERINGUE)
	for i in 4:
		begin(yaw(i*Orbit.STEP).z*108,yaw(i*Orbit.STEP))
		var mark:int=STREETS[i]
		var door_color:=mix_color(mark,TOAST,0.10)
		box(v(0,68,-4),64,40,7,BISCUIT)
		box(v(0,69),62,38,6,0xffeac0 if not night else 0xc5b7f3)
		for side in [-1,1]:
			box(v(62*side,71),5.4,42,7,TOAST)
			round_window(v(41*side,70,7),13.8,BROWN)
		door(v(0,31,9),20.2,door_color)
		# 棚布被分为厚实的条块，顶上是四面街区各自的花纹店招。
		for j in 7:
			var c:=mark if j%2==0 else MILK
			var x:float=(j-3)*18
			box(v(x,107,12),9.8,5,18,c,tilt(0.32))
			egg(v(x,100,27),10,8,6,c)
		coin(v(0,127,22),23,5,HAZEL)
		coin(v(0,127,26),21,4,GLAZE)
		emblem(i,v(0,128,32),14.5,mark)
		end()
	_roof()

func _roof() -> void:
	# 自上而下只看一座地标。每座城镇有不同的屋顶表情，各个方向都保留小镇轮廓。
	var cap:=v(0,137)
	begin(cap)
	match landmark:
		"clock","station","beacon","sail","weather":
			disk(v(0,12),84,13,84,mix_color(accent,CREAM,0.28))
			disk(v(0,35),45,25,45,IVORY)
			disk(v(0,57),51,6,51,second)
			for i in 4:
				begin(yaw(i*Orbit.STEP).z*44,yaw(i*Orbit.STEP))
				if landmark in ["clock","station"]:
					coin(v(0,34),19,4,TOAST)
					coin(v(0,34,4),16,2,MILK)
					rod(v(0,34,7),v(0,46,7),1.9,COCOA,true)
					rod(v(0,34,7),v(8,30,7),1.9,COCOA,true)
					bead(v(0,34,7),3.1,HONEY)
				else:
					coin(v(0,35),16,4,LEMON if landmark=="beacon" else SKY,Basis.IDENTITY,1)
					hoop(v(0,35,4),17,17,HAZEL,Basis.IDENTITY)
				end()
			cone(v(0,71),55,17,55,accent)
			if landmark=="weather":
				clip("weathervane",v(0,87))
				rod(v(-29,90),v(32,90),3,BROWN,true)
				cone(v(27,90),8,11,7,LEMON,roll(-PI*0.5))
				box(v(-24,90),7,8,5,CORAL)
				fixed()
			elif landmark=="sail":pennant(v(0,83),GOLD)
			else:bead(v(0,87),7.5,LEMON,0.98)
		"farm","home","snow","forest":
			var floor_color:=LEAF if landmark=="forest" else CREAM
			disk(v(0,5),91,6,91,floor_color)
			if landmark=="forest":
				begin(v(0,10),Basis.IDENTITY,0.75)
				treehouse()
				end()
			else:
				begin(v(0,9),Basis.IDENTITY,0.76)
				cottage(landmark=="farm")
				end()
				for s in [-1,1]:
					tree(v(s*62,6),0.6,"fir" if snow else "sprout",LEAF)
			if snow:
				egg(v(-20,75),28,6,22,GLAZE,roll(0.55))
				egg(v(18,77),30,7,28,IVORY,roll(-0.55))
		"shop","picnic":
			disk(v(0,4),89,6,89,second)
			for i in 4:
				var b:=yaw(i*PI*0.5)
				begin(b.z*56,b,0.48)
				if landmark=="shop":apple(v(0,46),33,ROSE if i%2 else LEAF)
				else:cupcake()
				end()
			begin(v(0,5),Basis.IDENTITY,0.67)
			market(landmark=="picnic")
			end()
		"mill","machine":
			disk(v(0,9),86,10,86,mix_color(accent,CREAM,0.22))
			if landmark=="mill":
				begin(v(0,17),Basis.IDENTITY,0.76)
				windmill()
				end()
			else:
				for i in 3:
					var b:=yaw(i*TAU/3.0)
					begin(b.z*36,b)
					cog(v(0,48),29,second if i%2 else accent,0.42 if i%2 else -0.42)
					end()
				disk(v(0,39),27,35,27,SKY)
				bead(v(0,78),13.5,LEMON)
		"bloom","heart":
			cone(v(0,13),87,22,87,second)
			for j in 6:
				var b:=yaw(j*TAU/6)
				egg(b.z*42+v(0,19),15,11,42,accent if j%2 else CANDY,b*tilt(0.2))
			clip("finial",v(0,59))
			if landmark=="bloom":
				for i in 2:
					flower(v(0,54),39,CANDY,yaw(i*PI),LEMON)
			else:
				heart(v(0,55),33,ROSE)
				heart(v(0,55,10),20,MILK)
			fixed()
		"roundabout","race":
			_carousel()
		"astral":
			disk(v(0,9),91,9,91,0x9782e0)
			begin(v(0,12),Basis.IDENTITY,0.72)
			dome()
			end()
			clip("orbiter",v(0,64))
			bead(v(72,63),12,LEMON)
			hoop(v(72,63),22,16,CANDY,tilt(0.93))
			fixed()
	end()

func _carousel() -> void:
	disk(v(0,9),89,8,89,accent)
	disk(v(0,39),13,34,13,BISCUIT)
	clip("roundabout",v(0,22))
	for i in 6:
		var b:=yaw(i*TAU/6)
		var center:=v(0,39)+b.z*58
		rod(center-v(0,25),center+v(0,24),3,TOAST)
		bead(center,13,STREETS[i%4])
		bead(center+b.x*10+v(0,8),7,GOLD)
		star(center+b.z*12,7.3,MILK,b)
	fixed()
	disk(v(0,63),79,5,79,CREAM)
	cone(v(0,76),82,18,82,accent)
	for i in 10:
		var b:=yaw(i*TAU/10)
		bead(v(0,59)+b.z*76,8.2,LEMON if i%2 else GLAZE)
	bead(v(0,93),8,GOLD)

func _park() -> void:
	# 树和小装饰只占四个街角。留空操作面前沿，避免枝条和路灯在旋转后挡住手里的道具。
	for i in 4:
		var b:=yaw((i+0.5)*Orbit.STEP)
		begin(b.z*201+v(0,10),b)
		var paint_color:=mix_color(second,LEAF,0.45)
		match environment:
			"palm","fir","orchard","fruit":
				var kind:=environment if environment!="orchard" else "bloom"
				tree(Vector3.ZERO,0.89 if kind in ["fir","palm"] else 0.77,kind,paint_color)
				tuft(v(-27,-2,12),0.8,LEAF,i)
			"clouds":
				rod(v(0,0),v(0,34),3.2,TOAST,true)
				cloud(v(0,37),0.75,GLAZE)
				for j in 3:
					egg(v((j-1)*12,19-4*(j%2),4),3,6,3,BLUEBERRY,roll(-0.25))
			"gears":
				rod(v(0,0),v(0,34),3.2,HAZEL,true)
				cog(v(0,35),22,second if i%2 else accent,0.58 if i%2 else -0.58)
				bead(v(0,35,8),5.6,LEMON)
			"ribbons":
				rod(Vector3.ZERO,v(0,62),3.1,TOAST)
				bead(v(0,62),6,GOLD)
				for j in 3:
					var col:=accent if j==0 else MILK if j==1 else second
					box(v(15,52-9*j,3),15.6,4.6,3.6,col,roll(-0.12))
				tuft(v(-10,0,0),0.95,paint_color,i)
			"flowers":
				for j in 3:
					var cap:=v((j-1)*21,29+18*(j%2),5*(j%2))
					rod(v((j-1)*16,-1),cap,2.7,LEAF,true)
					flower(cap,15.4,GLAZE if j!=1 else second,tilt(-0.18),LEMON)
				tuft(v(0,-2,9),1.25,LEAF,i)
			"stars":
				disk(v(0,6),12,7,12,second)
				rod(v(0,4),v(0,41),3,MERINGUE)
				star(v(0,45),21,GOLD,tilt(-0.17))
				star(v(0,45,6),12,GLAZE,tilt(-0.17))
		end()

func _fence() -> void:
	# 护栏只在转角出现。灯泡夹在两颗矮柱之间，沿圆形小镇的外缘排布。
	for i in 4:
		begin(Vector3.ZERO,yaw((i+0.5)*Orbit.STEP))
		for s in [-1,1]:
			var spot:=v(36*s,13,397)
			disk(spot,7.7,13,7.7,MERINGUE)
			disk(spot+v(0,11),9.1,4,9.1,TOAST)
			bead(spot+v(0,19),7.1,LEMON,0.82)
			rod(spot+v(0,5),v(0,13,401),3,CREAM,true)
			egg(v(27*s,12,376),16,9,16,mix_color(soil,peel,0.41))
		for j in 3:
			var spot:=v(17*(j-1),13.7+abs(j-1)*2,403)
			bead(spot,5.3,GOLD if j%2 else accent)
		if shore:
			for j in 4:
				egg(v((j-1.5)*12,10.3,371+3.2*(j%2)),8,3,5,GLAZE)
		elif snow:egg(v(0,13,380),23,8,15,GLAZE)
		else:tuft(v(-6,8,371),0.74,LIME,i*0.4)
		end()
