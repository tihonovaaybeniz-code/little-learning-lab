extends "res://paint/sheet.gd"
## 每颗印章占 64 × 64 个局部单位。按钮和釉面共用轮廓，印章颜色由孩子决定。
func make(id: int, c: Color):
	art.clear()
	var hi := c.lerp(PEARL,0.42)
	var lo := c.lerp(INK,0.26)
	var inlay := PEARL if c.get_luminance()<0.55 else EARTH
	match id:
		0:
			shape(oval(0,1,20,27,33),c,0)
			thread(curve([-12,11,-4,3,2,-6,12,-12]),hi,6)
			bead(14,-21,6,c,false)
		1:
			for i in 3:
				thread(wave(-26,-14+14*i,52,5.5,1.1,0.4),c if i!=1 else hi,7)
		2:
			shape(pts([0,-30,29,-1,0,30,-29,-1]),c,0)
			shape(pts([0,-16,16,0,0,16,-16,0]),inlay,0)
			bead(0,0,6,c,false)
		3:
			shape(curve([1,-28,13,-7,16,13,7,25,-7,25,-16,13,-12,-7],true),c,0)
			thread(curve([-7,11,-8,4,-6,-4]),hi,5)
		4:
			shape(pts([-11,0,-29,-14,-26,0,-29,16]),lo,0)
			shape(oval(5,0,23,17),c,0)
			shape(pts([1,-7,-7,-20,12,-15]),c,0)
			shape(oval(0,4,8,6,-25),hi,0)
			bead(16,-4,4,inlay,false)
		5:
			shape(curve([0,-3,17,5,22,20,13,25,0,22,-13,25,-22,20,-17,5],true),c,0)
			for i in 4:
				var a := deg_to_rad(-156.0+44.0*i)
				bead(24*cos(a),25*sin(a),6.8,c,false)
		6:flower(0,0,29,c,inlay,6)
		7:
			for s in [-1.0,1.0]:
				shape(oval(s*13,-8,12,18,32*s),c,0)
				shape(oval(s*12,13,10,12,137*s),c,0)
				bead(s*17,-11,6,hi,false)
				thread(pts([0,-10,8*s,-24]),lo,3.5)
			shape(oval(0,1,5,18),inlay,0)
		8:
			shape(burst(0,2,31,15,5),c,0)
			shape(burst(0,1,13,6.5,5),hi,0)
		9:
			shape(curve([-18,20,-19,-4,-6,-19,21,-24,18,2,3,17],true),c,0)
			thread(pts([-24,27,12,-13]),lo,4.6)
			thread(pts([-6,-11,-7,7,10,6]),lo,4.6)
		10:
			bead(0,0,28,c,false)
			bead(0,0,20,hi,false)
			for i in 3:
				var d := Vector2.from_angle(i*PI/3.0)*22.0
				thread(PackedVector2Array([-d,d]),c,5.5)
			bead(0,0,9,lo,false)
			bead(0,0,4,inlay,false)
		11:
			thread(pts([-11,17,-11,-13,20,-22,20,9]),c,7)
			shape(pts([-11,-17,23,-26,23,-12,-11,-4]),c,0)
			for s in [-1.0,1.0]:
				shape(oval(0.5+s*15.5,13.0-4*s,12,9,-18),c,0)
		12:
			for s in [-1.0,1.0]:
				shape(pts([s*2,1,s*24,23,s*13,22,s*9,29,-s*4,4]),lo,0)
				shape(curve([0,-4,s*22,-19,s*28,-7,s*24,12,0,3],true),c,0)
				thread(pts([s*4,-1,s*17,-5]),hi,4.0)
			bead(0,0,9,hi,false)
		13:
			shape(box(-22,-25,44,47,6),c,0)
			thread(pts([0,-23,0,20]),inlay,5.0)
			thread(pts([-19,-3,20,-3]),inlay,5.0)
			thread(pts([-25,23,25,23]),lo,7.0)
		14:
			for i in 8:
				var d := Vector2.from_angle(i*TAU/8.0)
				thread(PackedVector2Array([d*22,d*28.0]),c,5.3)
			bead(0,0,17.5,c,false)
			bead(-4,-5,5,hi,false)
		15:
			bead(0,0,28,c,false)
			for s in [-1.0,1.0]:
				thread(arc(11*s,-4,5.3,6,186,354),inlay,4.1)
			thread(arc(0,4,12,11,13,167),inlay,4.7)
		16:
			for i in 4:
				var p := pts([0,0,-7,-28,21,-22,9,-8])
				for k in p.size():p[k]=p[k].rotated(i*PI/2)
				shape(p,c if i%2==0 else hi,0)
			bead(0,0,7,inlay,false)
		17:
			shape(curve([1,-27,-15,-24,-26,-9,-25,9,-10,24,10,25,24,14,27,4,17,9,3,7,-6,-3,-6,-16],true),c,0)
			shape(burst(14,-11,11,4.5,4),c,0)
		18:
			thread(curve([0,10,-4,20,3,28]),lo,4)
			shape(pts([0,7,-7,18,7,18]),lo,0)
			shape(oval(0,-8,19,21),c,0)
			thread(arc(0,-8,11,13,188,248),hi,5)
		19:
			for i in 8:
				var d := Vector2.from_angle(i*TAU/8.0)
				thread(PackedVector2Array([d*19,d*25]),c,10)
			bead(0,0,23,c,false)
			bead(0,0,12,inlay,false)
			bead(0,0,6,c,false)
	return self
