extends "res://paint/outing/glyph.gd"
## 与画室共用画笔、橡皮和撤销图形，其余图标用本活动的小鱼、海水和漂流瓶。
func _fish(x: float, y: float, k: float, tint: Color, side: float = 1.0) -> void:
	var wall := tint.darkened(0.31)
	shape(pts([x-7*side*k,y,x-27*side*k,y-16*k,x-25*side*k,y+15*k]),tint.lightened(0.15),2.1,wall)
	shape(oval(x+4*side*k,y,21*k,15*k),tint,2.2,wall)
	thread(arc(x+4*side*k,y,13*k,13*k,138,226),PEARL,4.7*k)
	bead(x+13*side*k,y-3*k,3.7*k,INK,false)
	bead(x+14*side*k,y-4*k,1.3*k,WHITE,false)

func _waves(y: float, c: Color) -> void:
	for i in 2:
		thread(wave(-26,y+i*9,52,3.7,1.5),c.lerp(WHITE,i*0.32),5.4)

func _bottle() -> void:
	shape(box(-17,-11,34,37,10),SKY,2.5,LAGOON)
	shape(box(-9,-20,18,14,4),SKY,2.5,LAGOON)
	shape(box(-12,-28,24,12,3),HONEY,2.2,RUST)
	thread(pts([-11,-15,11,-15]),MINT,6)
	shape(box(-10,-2,20,19,3),PEARL,0)
	shape(heart(0,6,7),ROSE,0)
	thread(pts([-12,11,-12,3]),WHITE,2.1)

func draw_item(key: String, color: Color, option: int = 0):
	art.clear()
	match key:
		"change":
			_fish(0,3,0.95,ORANGE)
			thread(arc(-1,3,26,27,210,307),LAGOON,5.5)
			thread(pts([9,-27,18,-18,7,-15]),LAGOON,4.5)
		"sea":
			_fish(-2,-8,0.78,ORANGE)
			_waves(11,BLUE)
		"send":
			_fish(-3,-4,0.86,LEMON)
			_waves(15,WHITE)
			bead(22,-22,5,WHITE)
			bead(27,-12,3.4,PEARL)
		"route":
			thread(curve([-24,19,0,17,8,4,-9,-6,-4,-18,14,-21]),color,4.6)
			for i in 3:bead(-22+i*9,19-2*i,3.6,PEARL)
			_fish(11,-15,0.53,ORANGE)
		"feed":
			shape(box(-24,-23,28,28,8),GOLD,2.4,HONEY)
			thread(pts([-22,-18,1,-18]),PEARL,3.7)
			shape(heart(-10,-6,7),ROSE,0)
			for i in 4:bead(8+5*i,-10+10*i,6.3,[ROSE,TEAL,PURPLE,ORANGE][i])
		"pair":
			_fish(-8,-10,0.72,ORANGE)
			_fish(8,13,0.72,TEAL,-1.0)
			shape(heart(17,-16,10),ROSE,0)
		"new":
			pencil(ROSE)
			bead(-18,-16,13.0,LAGOON)
			thread(pts([-25,-16,-11,-16]),PEARL,4.5)
			thread(pts([-18,-23,-18,-9]),PEARL,4.5)
		"teaching":
			if option==0:
				shape(box(-20,-19,40,38,8),SKY,2.2,LAGOON)
				pencil(TEAL)
			else:
				bead(0,-4,18,GOLD)
				shape(burst(1,-5,13,6,5),PEARL,0)
				for i in [-1,1]:thread(pts([i*20,-17,i*25,-22]),ORANGE,4)
				thread(pts([-9,16,9,16]),HONEY,6)
				thread(pts([-5,23,5,23]),HONEY,5)
		"mirror":
			for d in [-1,1]:
				shape(oval(16*d,-9,10,15,d*28),color,2.3,color.darkened(0.26))
				shape(oval(14*d,12,9,11,d*-23),color.lightened(0.3),2,color.darkened(0.25))
				bead(18*d,-13,4,PEARL,false)
			for i in 5:thread(pts([0,-24+11*i,0,-18+11*i]),LAGOON,3.5)
		"tool":
			if option!=2:return build("brush",color,option)
			thread(curve([-24,-16,-13,10,3,19,21,4,24,-16]),TEAL,3.4)
			for point in [[-23,-14],[-17,4],[-5,17],[12,14],[22,0],[24,-17]]:
				bead(point[0],point[1],7.8,color)
		"dot":
			bead(0,0,10+8*option,color)
		"album":
			shape(box(-24,-22,48,45,7),TEAL,2.4,LAGOON)
			thread(pts([-14,-18,-14,18]),LEMON,4)
			_fish(5,1,0.51,ORANGE)
		"bottle":_bottle()
		"recover":
			_bottle()
			bead(17,11,14,TEAL)
			thread(pts([9,11,15,18,25,4]),WHITE,4.2)
		"copy":
			shape(box(-24,-24,35,39,5),SKY,2.6,LAGOON)
			shape(box(-10,-12,35,39,5),PEARL,2.6,HONEY)
			_fish(8,7,0.52,ORANGE)
		"coral":
			for j in [-1,0,1]:
				thread(curve([0,22,0,1,17*j,-4,18*j,-24+absi(j)*12]),CORAL,9)
				bead(18*j,-23+absi(j)*12,5.1,GOLD)
			thread(pts([-19,23,19,23]),HONEY,8)
		"grass":
			for j in [-1,0,1]:
				thread(curve([0,21,16*j,1,9*j,-12,21*j,-24+absi(j)*8]),[LIME,TEAL,MOSS][j+1],10)
			thread(pts([-19,23,19,23]),HONEY,8)
		"shell":
			for i in 7:
				var a := -2.7+0.38*i
				shape(oval(14*cos(a),16+20*sin(a),24,7,rad_to_deg(a)),ROSE.lightened(i*0.055),1,CORAL)
			bead(0,12,12,PEARL)
		"moon":
			bead(-4,0,23,PURPLE)
			shape(burst(-6,2,16,7.5,5),LEMON,0)
			shape(burst(19,-17,10,4.0,4),GOLD,0)
		"guide_mark":_hand()
		_:return build(key,color,option)
	return self
