extends "res://paint/sheet.gd"

## 小印章以半径 24 为标准，绘制时按各幕比例缩放。形状、质感也随故事变化，
## 比如果盘里四支笔有四种水果，花边上的花朵与圆点按位置交替。
const EDGE := Color("#74454c")

func build(kind: String, c: Color, pick: int) -> void:
	var rim := c.darkened(.31)
	var pale := c.lightened(.52)
	match kind:
		"dew","water":
			shape(disc(0,0,20),Color(c,.86),2.8,Color.WHITE,2)
			thread(arc(0,0,15,15,19,105),pale,3)
			bead(-6,-7,5,WHITE,false)
			bead(2,-12,2,WHITE,false)
		"bubble":
			shape(disc(0,0,20),Color(c,.26),3,WHITE)
			thread(arc(0,0,17,17,16,126),c,3)
			thread(arc(0,0,15,15,192,253),WHITE,4)
			bead(8,-8,3,WHITE,false)
		"bloom","flower":
			for i in 5+pick:
				var angle := TAU*i/(5.0+pick)-PI*.5
				var p := Vector2.from_angle(angle)*13.0
				shape(oval(p.x,p.y,9.5,7.4,rad_to_deg(angle)),c,1.5,rim,1)
				var d := p*.69
				thread(PackedVector2Array([d,d*1.42]),pale,2)
			bead(0,0,8,LEMON)
			bead(1,1,4,ORANGE,false)
		"spots":
			match pick:
				0:shape(disc(0,0,20),c,2,PEARL,1.7)
				1:shape(heart(0,-1,21),c,2,PEARL,1.7)
				2:shape(burst(0,0,22,13,5),c,2,PEARL,1.7)
				3:flower(0,0,22,c,LEMON)
			bead(-6,-7,4,Color(WHITE,.65),false)
		"tile","block":
			var y := 20.0 if kind=="tile" else 14.0
			shape(box(-21,-y,42,y*2,4),c,2.2,rim,2)
			thread(pts([-16,-y+5,13,-y+5]),pale,2.2)
			if kind=="tile":
				shape(pts([-11,1,0,-10,11,1,0,12]),pale,1.8,rim)
				bead(0,1,3,c,false)
			else:
				for x in [-11,11]:bead(x,2,4,pale)
		"fruit":
			match pick:
				0:
					shape(curve([0,-13,12,-15,19,-4,15,12,7,19,0,17,-8,19,-16,12,-19,-4,-12,-15],true),c,2,EDGE)
					thread(curve([0,-10,2,-17,6,-21]),EARTH,3)
					leaf(1,-16,11,14,-66,LIME)
					bead(-8,-7,4,Color(WHITE,.7),false)
				1:
					shape(disc(0,1,19),c,2,EARTH,1.7)
					thread(arc(0,1,14,14,212,249),LEMON,3)
					leaf(1,-16,10,14,64,LIME)
					for i in 3:bead(4+5*i,10-i*i,1.7,EARTH,false)
				2:
					shape(arc(0,-7,21,25,0,180),LIME,2,TEAL,1.5)
					shape(arc(0,-7,18,20,0,180),RED,1.6,PEARL)
					for x in [-8,0,8]:bead(x,4 if x==0 else 0,2,INK,false)
				3:
					for x in [-12,0,12]:bead(x,-6,8,c)
					for x in [-6,6]:bead(x,5,8,c)
					bead(0,15,7,c)
					leaf(0,-12,12,16,59,LIME)
		"paw":
			for i in 4:
				var p := Vector2.from_angle(-2.63+i*.70)*16
				bead(p.x,p.y,5.7,c,false)
			shape(oval(0,7,12,10),c,1.8,rim)
			thread(arc(0,7,9,7,196,255),pale,2.3)
		"bead":
			shape(disc(0,0,19),c,2.5,WHITE,1.4)
			thread(arc(0,0,13,13,185,246),pale,3.7)
		"gem","dust":
			shape(burst(0,0,22,11.8,5),c,2.3,WHITE,2)
			gleam(-4,-5,6,WHITE)
		"leaf":
			shape(curve([-16,14,-16,-4,-3,-17,18,-19,16,3,3,14],true),c,2,rim,1.8)
			thread(pts([-20,20,10,-10]),rim,2.8)
			for k in [-9,1]:
				thread(pts([k,-k,k-1,-k-9]),rim,1.7)
				thread(pts([k,-k,k+9,-k+1]),rim,1.7)
		"snow":
			shape(disc(0,0,18),Color(WHITE,.68),2.5,c)
			for i in 6:
				var v := Vector2.from_angle(TAU*i/6)
				var corner := v.orthogonal()*4
				thread(PackedVector2Array([Vector2.ZERO,v*20.0]),c,2.8)
				thread(PackedVector2Array([v*15.0-corner,v*11.0,v*15.0+corner]),c,2.5)
			bead(0,0,4.8,WHITE)
		"balloon":
			shape(oval(0,-3,16,19),c,2,rim,1.2)
			shape(pts([0,15,-4,21,4,21]),c,1.5,rim)
			thread(arc(0,-3,11,14,194,249),pale,3)
		"beat":
			shape(disc(0,0,21),c,2,PEARL,2)
			thread(pts([-5,7,-5,-9,8,-12,8,3]),PEARL,3.7)
			for p in [Vector2(-9,8),Vector2(4,4)]:shape(oval(p.x,p.y,5.5,4.4,-22),PEARL,0)
		"patch":
			shape(box(-20,-17,40,34,6),c,2,rim,1.4)
			for i in 4:
				for y in [-13,13]:thread(pts([-13+i*7,y,-10+i*7,y]),PEARL,1.7)
			shape(heart(0,-1,10),PEARL,0)
		"button":
			shape(disc(0,0,20),c,2.5,rim,2)
			thread(disc(0,0,15),pale,2.5)
			for x in [-5,5]:bead(x,0,3.8,rim,false)
			thread(pts([-5,0,5,0]),PEARL,2.8)
		"window":
			var panel := disc(0,0,19)
			match pick:
				1:panel=box(-17,-19,34,38,4)
				2:panel=curve([-15,17,-16,-6,-10,-16,0,-20,10,-16,16,-6,15,17],true)
				3:panel=pts([-16,17,-16,-7,0,-21,16,-7,16,17])
			shape(panel,LAMP_GLOW,4,c,2)
			thread(pts([-13,0,13,0]),c,3.2)
			thread(pts([0,-14,0,14]),c,3.2)
			thread(pts([-20,19,20,19]),rim,4)
		"gift","dream":
			match pick:
				0:shape(heart(0,-2,20),c,2.7,WHITE,2)
				1:shape(burst(0,0,22,12,5),c,2.7,WHITE,2)
				2:flower(0,0,22,c,LEMON)
				3:
					for i in 3:thread(arc(0,8,19-6*i,20-6*i,180,360),[c,GOLD,ROSE][i],6)
					for x in [-16,16]:bead(x,9,7,WHITE)
		"friend":
			for side in [-1,1]:
				if pick%2==0:shape(oval(side*10,-11,6,11,side*21),c,1.8,rim)
				else:shape(pts([side*3,-9,side*16,-20,side*17,-1]),c,1.8,rim)
			shape(oval(0,3,19,16),c,2,rim)
			face(0,1,8,.42)
		_:bead(0,0,18,c)

const LAMP_GLOW := Color("#fff3a7")
