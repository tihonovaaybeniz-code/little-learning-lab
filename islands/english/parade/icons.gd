extends RefCounted
## 同一个动作符号用于口令键、节目卡和拖动反馈。颜色之外，演员还有固定的几何标记。
const Lines=preload("res://english/parade/lines.gd")
const INK:=Color("563535")
const PAPER:=Color("fff9e9")
const GOLD:=Color("ffbf38")
const SEAT:=[Color("d34260"),Color("008575"),Color("8052b8"),Color("ce6816")]
const TINT:={
	"jump":Color("ffdc91"),"spin":Color("e0ccfb"),"wiggle":Color("ffc9d5"),"freeze":Color("bce9ff"),
	"grow":Color("c4edab"),"slide":Color("a7eadc"),"fly":Color("d7d7ff"),"shrink":Color("c8defe")
}
const DEEP:={
	"jump":Color("8d400d"),"spin":Color("623392"),"wiggle":Color("9b2547"),"freeze":Color("175884"),
	"grow":Color("296034"),"slide":Color("08615d"),"fly":Color("4d4397"),"shrink":Color("304e89")
}

static func dot(s,p:Vector2,r:float,c:Color) -> void:
	s.draw_circle(p,r,c,true,-1,true)

static func stroke(s,points:Array,c:Color,w:float) -> void:
	s.draw_polyline(PackedVector2Array(points),c,w,true)
	dot(s,points[0],w*.5,c)
	dot(s,points[-1],w*.5,c)

static func poly(s,points:Array,c:Color) -> void:
	s.draw_colored_polygon(PackedVector2Array(points),c)

static func arrow(s,tip:Vector2,axis:Vector2,r:float,c:Color) -> void:
	var end:=tip-axis*r
	var left:=axis.orthogonal()*r*.67
	poly(s,[end-left,tip,end+left],c)

static func badge(s,seat:int,p:Vector2,r:float) -> void:
	if seat==Lines.ALL:
		for i in 4:
			var off:=Vector2(-.51 if i%2==0 else .51,-.5 if i<2 else .5)
			badge(s,i,p+off*r,r*.49)
		return
	var c:Color=SEAT[seat]
	match seat:
		0:
			for sign_x in [-1.0,1.0]:dot(s,p+Vector2(.4*sign_x,-.29)*r,r*.54,c)
			poly(s,[p+Vector2(-.87,-.02)*r,p+Vector2(0,.91)*r,p+Vector2(.87,-.02)*r],c)
		1:
			for j in 5:dot(s,p+Vector2.from_angle(j*TAU/5.0-PI*.5)*r*.56,r*.43,c)
			dot(s,p,.25*r,Color("fff19b"))
		2:s.star(p,r*.96,c)
		3:
			poly(s,[p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r],c)
			dot(s,p,.29*r,PAPER)
	if r>13:dot(s,p+Vector2(-.29,-.36)*r,.11*r,Color(1,1,1,.75))

static func _face(s,p:Vector2,r:float,c:Color,angle:float=0.0) -> void:
	dot(s,p,r,c)
	dot(s,p,r*.84,PAPER)
	for side in [-1.0,1.0]:
		dot(s,p+Vector2(.34*side,-.095).rotated(angle)*r,r*.115,INK)
		if r>=16:dot(s,p+Vector2(.52*side,.17).rotated(angle)*r,r*.12,Color("ffb0a2"))
	s.draw_arc(p+Vector2(0,.085).rotated(angle)*r,.26*r,.35+angle,PI-.35+angle,11,INK,maxf(r*.097,1.4),true)

static func speaker(s,p:Vector2,call:bool) -> void:
	var c:=Color("b95655") if call else Color("956336")
	for side in [-1,1]:
		if call:
			var a:=p+Vector2(8*side,-13)
			var b:=p+Vector2(12*side,-31)
			stroke(s,[a,b],c,17)
			stroke(s,[a,b],PAPER,11)
			stroke(s,[a,b],Color("ffb5b5"),5)
		else:
			dot(s,p+Vector2(18*side,-17),12,c)
			dot(s,p+Vector2(18*side,-17),7,Color("ffdfa6"))
	_face(s,p,25,c)

static func action(s,verb:String,p:Vector2,r:float) -> void:
	var c:Color=DEEP[verb]
	var w:=maxf(2.0,r*.105)
	match verb:
		"jump":
			stroke(s,[p+Vector2(-.59,.91)*r,p+Vector2(.54,.91)*r],c,w)
			for side in [-1.0,1.0]:
				stroke(s,[p+Vector2(.35*side,.49)*r,p+Vector2(.35*side,.67)*r],c,w*.82)
			_face(s,p+Vector2(-.12,-.28)*r,r*.6,c)
			stroke(s,[p+Vector2(.77,.33)*r,p+Vector2(.77,-.44)*r],c,w)
			arrow(s,p+Vector2(.77,-.83)*r,Vector2.UP,.45*r,c)
		"spin":
			_face(s,p,.53*r,c)
			s.draw_arc(p,.83*r,-.55,4.08,30,c,w,true)
			arrow(s,p+Vector2(-.09,-.9)*r,Vector2(.89,-.46),.54*r,c)
		"wiggle":
			_face(s,p,.55*r,c,-.3)
			for side in [-1.0,1.0]:
				var points:=[]
				for j in 18:
					var u:=j/17.0
					points.append(p+Vector2(side*(.82+sin(u*TAU)*.13),u*1.29-.65)*r)
				stroke(s,points,c,w)
		"freeze":
			for j in 6:
				var a:=Vector2.from_angle(j*TAU/6.0-PI*.5)
				stroke(s,[p,p+a*.96*r],c,w)
				if r>=20:
					var h:=a.orthogonal()*.19
					stroke(s,[p+(a*.81+h)*r,p+a*.64*r,p+(a*.81-h)*r],c,w*.75)
			_face(s,p,.415*r,c)
		"grow","shrink":
			var big:=verb=="grow"
			for j in 4:
				var a:=Vector2.from_angle(j*TAU/4.0+PI*.25)
				var tip:=1.23 if big else .46
				stroke(s,[p+a*(.65 if big else 1.12)*r,p+a*.87*r],c,w)
				arrow(s,p+a*tip*r,a if big else -a,r*.42,c)
			_face(s,p,(.65 if big else .37)*r,c)
		"slide":
			_face(s,p+Vector2(-.19,-.14)*r,r*.54,c,.19)
			stroke(s,[p+Vector2(-.84,.56)*r,p+Vector2(.64,.56)*r],c,w)
			arrow(s,p+Vector2(1,.56)*r,Vector2.RIGHT,.49*r,c)
		"fly":
			for side in [-1.0,1.0]:
				for j in 3:
					var a:=p+Vector2(.25*side,.18*j)*r
					var b:=p+Vector2((.96-.11*j)*side,-.47+.34*j)*r
					stroke(s,[a,b],c,.32*r)
					stroke(s,[a,b],PAPER,.17*r)
			_face(s,p,.482*r,c)
			s.star(p+Vector2(.41,-.74)*r,r*.2,c)
