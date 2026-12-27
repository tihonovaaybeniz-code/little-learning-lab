extends "res://paint/sheet.gd"
## 图标以小手、彩泥、窑火、画笔和展台这些实物作线索。未识字时也能循图操作。
const Clay = preload("res://paint/outing/clay.gd")
const DARK := Color("#783f31")
const RUST := Color("#bf643b")
const CLAY := Color("#e49665")
const FOG := Color("#faeedc")
const LAGOON := Color("#287e91")
const CORAL := Color("#ed634b")
const SOFT := Color("#e1f9e6")

func pencil(c: Color) -> void:
	thread(pts([-14,14,19,-20]),DARK,14)
	thread(pts([-14,14,19,-20]),GOLD,9)
	thread(pts([-1,1,19,-20]),HONEY,5)
	thread(pts([2,-3,14,-16]),LEMON,2.5)
	thread(pts([-12,13,-5,6]),FOG,12)
	thread(pts([-11,14,-6,9]),SKY,8)
	shape(curve([-10,11,-7,20,-17,27,-29,24,-22,19,-19,11],true),c,1.5,c.darkened(0.16))

func bowl(x: float, y: float, r: float, c: Color) -> void:
	thread(pts([x-r*0.36,y+0.64*r,x+r*0.36,y+0.64*r]),HONEY,0.18*r)
	shape(arc(x,y,r,r*0.66,0,180),PEARL,r*0.075,HONEY)
	shape(oval(x,y,r,r*0.34),PEARL,r*0.074,HONEY)
	shape(oval(x,y+0.04*r,0.84*r,0.247*r),c,0)

func pot(body: Dictionary, x: float, y: float, r: float, c: Color, finish: int = -1) -> void:
	var wid := 0.0
	for rad in body.r:wid=maxf(wid,rad)
	var z: float=2*r/maxf(wid*2.0,body.h+body.r[-1]*0.27)
	var base: float=y+body.h*z*0.5
	var top: float=base-body.h*z
	var a: float=body.r[-1]*z
	var profile := PackedVector2Array()
	for i in Clay.SECTIONS+1:profile.append(Vector2(x+body.r[i]*z,lerpf(base,top,i/float(Clay.SECTIONS))))
	for i in range(Clay.SECTIONS,-1,-1):profile.append(Vector2(x-body.r[i]*z,lerpf(base,top,i/float(Clay.SECTIONS))))
	shape(profile,c,r*0.082,c.lerp(DARK,0.57))
	shape(oval(x,top,a,a*0.22),c.lerp(DARK,0.72),r*0.089,c.lightened(0.27))
	var belt: float=body.r[12]*z
	var start := Vector2(x-0.64*belt,y-0.27*body.h*z)
	var end := Vector2(x-0.73*belt,y+0.09*body.h*z)
	thread(PackedVector2Array([start,end]),c.lightened(0.44),r*0.096)
	if finish<0:
		thread(arc(x,y+0.08*r,0.84*belt,r*0.154,4,176),c.lightened(0.58),r*0.14)
	elif finish==0:
		thread(pts([x+0.4*belt,y-r*0.27,x+0.4*belt,y+r*0.18]),WHITE,r*0.15)
		shape(burst(x-0.16*r,y-0.15*r,r*0.32,r*0.107,4),PEARL,0)
	elif finish==1:
		shape(oval(x,y-r*0.10,belt*0.38,r*0.46,15),c.lightened(0.2),0)
	elif finish==2:
		for i in 11:
			var u := (fposmod(i*0.382,1.0)-0.5)*1.50
			bead(x+belt*u,y+(i/5.0-1)*r*0.48,r*(0.034+0.024*(i%2)),LEMON if i%2==1 else WHITE,false)
		shape(burst(x+0.23*r,y-0.21*r,r*0.155,r*0.049,4),WHITE,0)

func _flame() -> void:
	shape(curve([-21,8,-17,-8,-12,-4,-6,-13,-3,-27,10,-20,15,-5,20,-9,23,5,17,20,1,27,-14,22],true),CORAL,2.6,RUST)
	shape(curve([-12,12,-8,2,-3,7,4,-9,10,1,15,13,6,24,-7,23],true),GOLD,0)
	shape(curve([-5,16,0,9,7,17,2,23],true),LEMON,0)

func _palm(c: Color, detail: Color) -> void:
	for i in 4:
		var x := i*8-10
		var y: int=[-19,-25,-22,-17][i]
		thread(pts([x,3,x,y]),detail,13)
	for i in 4:
		var x := i*8-10
		var y: int=[-19,-25,-22,-17][i]
		thread(pts([x,4,x,y]),c,10)
	shape(curve([-15,-2,-12,0,18,-2,19,11,12,23,-6,23,-16,14,-26,2,-23,-5,-17,-3],true),c,0)
	thread(curve([-14,-3,-20,-6,-26,-3,-26,4,-9,23,-2,25,11,24,19,14,19,-6]),detail,2.3)
	thread(pts([-5,24,11,24]),MINT,11)
	thread(pts([-5,22,9,22]),SOFT,3)

func _hand() -> void:
	shape(curve([-14,-6,-13,-23,-8,-28,-2,-25,-1,-9,6,-8,16,-3,20,5,18,16,13,24,-7,25,-15,16,-26,2,-24,-5,-18,-6,-14,0],true),Color("#ffdfa6"),3,DARK)
	thread(pts([-6,24,12,24]),TEAL,10)
	thread(pts([-10,-23,-10,-16]),PEARL,3)

func build(name: String, c: Color, choice: int = 0):
	art.clear()
	match name:
		"shape":_palm(Color("#ffcf8b"),RUST)
		"hand":_hand()
		"glaze":
			shape(curve([0,-27,18,-3,20,12,7,25,-11,24,-21,10,-18,-3],true),c,2.8,c.lerp(INK,0.33))
			thread(curve([-6,-6,-11,3,-10,9]),c.lightened(0.72),5.5)
			bead(-6,15,2.8,PEARL,false)
		"paint":pencil(c)
		"stamp":
			thread(pts([-18,24,18,24]),c,6)
			shape(box(-23,1,46,17,6),c.lightened(0.3),3,c.lerp(DARK,0.41))
			thread(pts([-19,15,19,15]),RUST,5)
			thread(pts([0,-10,0,0]),RUST,15)
			bead(0,-16,13,ORANGE)
		"form":pot(Clay.form(choice),0,2,26,c)
		"finish":pot(Clay.form(3),0,1,27,c,choice)
		"new":
			shape(curve([-26,14,-24,-1,-16,-13,-3,-15,13,-10,25,6,23,16,5,20,-11,20],true),CLAY,2,RUST)
			thread(curve([-18,5,-12,-5,-5,-9]),PEACH,5)
			bead(15,-13,15,TEAL)
			thread(pts([15,-20,15,-6]),PEARL,5)
			thread(pts([8,-13,22,-13]),PEARL,5)
		"soften":
			shape(box(-26,-10,51,29,10),GOLD,3,ORANGE)
			shape(box(-26,-17,51,23,9),LEMON,2,ORANGE)
			for i in 5:bead(-17+i*8,-9+(i%2)*8,3,ORANGE,false)
			bead(19,-20,8,SKY)
			bead(5,-24,4,SKY)
		"blend":
			bowl(-12,-8,16,ROSE)
			bowl(13,-14,15,SKY)
			bowl(4,10,20,PURPLE)
		"colors":
			for i in 7:
				var d := Vector2.from_angle(i*TAU/7)*20
				bead(d.x,d.y,8,[RED,ORANGE,GOLD,LIME,TEAL,BLUE,PURPLE][i])
			bead(0,0,15,PEARL,false)
			bead(0,0,12,c)
		"brush":
			match choice:
				0:pencil(c)
				1:
					for i in 5:thread(arc(0,10,26-i*5,28-i*5,180,360),[RED,GOLD,LIME,TEAL,PURPLE][i],6)
					for s in [-1,1]:
						bead(13*s,14,7,PEARL,false)
						bead(21*s,10,8,PEARL,false)
						bead(26*s,15,6,PEARL,false)
				2:
					thread(oval(0,-6,25,10),c.darkened(0.15),6)
					thread(arc(0,5,25,11,0,180),c,11)
					for s in [-1,1]:thread(pts([25*s,-6,25*s,5]),c.darkened(0.12),6)
				3:
					shape(pts([-23,5,5,-23,23,-5,-5,23,-23,19]),ROSE,3,RUST)
					shape(pts([-14,-4,3,-21,22,-4,5,13]),MINT,2,TEAL)
					thread(pts([-22,24,-6,24]),RUST,4.5)
		"spin","half":
			var extent := 411 if name=="spin" else 282
			var path := arc(0,3,23,15,96,extent)
			thread(path,c,7)
			if name=="spin":
				thread(pts([19,2,15,15,27,18]),c,6.5)
			else:
				thread(pts([-1,-22,10,-12,-1,-3]),c,6)
				for i in 3:bead(15+i*4,13-i*6,3.4,c,false)
		"inside":
			shape(oval(0,0,27,19),c,3,INK)
			shape(oval(0,-1,19,12),c.darkened(0.45),2.5,PEARL)
			shape(oval(0,3,12,5),c.darkened(0.18),0)
		"shelf":
			pot(Clay.form(6),-16,5,12,TEAL)
			pot(Clay.form(2),0,-4,19,CORAL)
			pot(Clay.form(3),17,6,12,PURPLE)
			thread(pts([-26,20,26,20]),EARTH,8)
			thread(pts([-26,17,26,17]),GOLD,5)
		"fire":_flame()
		"idea":
			bead(0,-7,20,GOLD)
			thread(pts([-6,23,6,23]),RUST,6)
			thread(pts([-10,15,10,15]),ORANGE,7)
			thread(pts([-2,10,-6,-8,1,-4,6,-9,3,10]),PEARL,3.2)
		"map":
			shape(pts([-25,-12,-9,-19,8,-14,25,-21,25,15,7,23,-8,18,-25,24]),LIME,2,MOSS)
			thread(curve([-15,18,-8,7,8,6,17,-9]),PEARL,5)
			shape(curve([0,11,-15,-9,-8,-24,7,-24,15,-10],true),CORAL,2,DARK)
			bead(0,-12,7,PEARL)
		"check":thread(pts([-18,0,-5,15,22,-15]),c,8.3)
		"book":
			shape(box(-23,-22,46,44,7),ROSE,2,RUST)
			thread(pts([-12,-19,-12,19]),LEMON,4)
			shape(burst(6,0,13,6,5),PEARL,0)
		"pin":
			bead(0,0,24,c)
			bead(0,0,16,PEARL,false)
			bead(0,0,10,c)
		"prev","next":
			var s := 1 if name=="next" else -1
			thread(pts([-8*s,-18,11*s,0,-8*s,18]),c,9)
		"close":
			thread(pts([-15,-15,15,15]),c,8)
			thread(pts([15,-15,-15,15]),c,8)
		"undo","redo","retry":
			var s := -1 if name=="redo" else 1
			thread(curve([-18*s,-7,6*s,-10,22*s,4,18*s,16,6*s,19]),c,7)
			thread(pts([-11*s,-21,-24*s,-6,-9*s,6]),c,7)
		"pause":
			for s in [-1,1]:thread(pts([s*10,-16,s*10,16]),c,9)
		"trash":
			shape(box(-15,-11,30,33,7),CORAL,2.5,RUST)
			thread(pts([-20,-14,20,-14]),RUST,6)
			thread(pts([-6,-21,6,-21]),CORAL,6)
			for s in [-1,1]:thread(pts([6*s,-4,6*s,14]),PEARL,3.8)
		"star":shape(burst(0,1,28,15,5),GOLD,2.5,ORANGE)
		"add":
			thread(pts([-15,0,15,0]),c,7)
			thread(pts([0,-15,0,15]),c,7)
	return self
