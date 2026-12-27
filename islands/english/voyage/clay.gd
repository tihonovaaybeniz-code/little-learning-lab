extends "res://islets/studio.gd"
## 沿用小镇的软陶、釉面、接触阴影和批量网格。每个活动关节记录自己的局部坐标系。
const Layout=preload("res://english/voyage/layout.gd")
const Lines=preload("res://english/voyage/lines.gd")
const Journal=preload("res://english/voyage/journal.gd")
const Phase=Journal.Phase
const VANILLA:=0xfff4d7
const GLAZE:=0xfffcf1
const SPICE:=0xb04e31
const ROAST:=0x854133
const MOSS:=0x248670
const TEAL:=0x039f9f
const WAVE:=0x4bcfc4
const CHERRY:=0xe44356
const PAPAYA:=0xff9255
const PEACH:=0xffc683
const CURRY:=0xf2a332
const MARINE:=0x226b97
const BLUE:=0x387aca
const IRIS:=0x8561cb
const VIOLET:=0x694493
const INK:=0x383253
const METAL:=0x486384
const STEEL:=0x89a8c4
const CHALK:=0xc0dded
const PISTACHIO:=0xc8dc66
const FERN:=0x409b59
const PALETTES:=[
	[CHERRY,TEAL,GOLD,IRIS],[BLUE,PAPAYA,LEMON,TEAL],[IRIS,ROSE,SKY,MOSS],[MOSS,TEAL,CURRY,CHERRY]
]
# 幼儿常见的单层 a、g，升部和降部占同一条书写基线。短圆棒焊在积木表面，随积木一起移动。
const CURVE:=[18,0,17,8,13,15,7,19,0,20,-7,19,-13,15,-17,8,-18,0,-17,-8,-13,-15,-7,-19,0,-20,7,-19,13,-15,17,-8,18,0]
const SCRIPT:={
	"a":[CURVE,[18,20,18,-20]],
	"b":[[-18,33,-18,-20],CURVE],
	"c":[[16,15,8,19,0,20,-9,18,-15,12,-18,4,-18,-4,-15,-12,-9,-18,0,-20,8,-19,16,-15]],
	"d":[[18,33,18,-20],CURVE],
	"e":[[-17,0,18,0,17,8,13,15,7,19,0,20,-8,19,-14,14,-18,6,-18,-4,-15,-12,-9,-18,0,-20,8,-19,15,-15]],
	"f":[[-7,-20,-7,20,-5,28,1,33,8,34,14,32],[-17,14,10,14]],
	"g":[CURVE,[18,19,18,-22,15,-30,10,-35,2,-37,-7,-36,-14,-32]],
	"h":[[-16,33,-16,-20],[-16,6,-11,15,-4,19,5,20,12,17,16,10,16,-20]],
	"i":[[0,17,0,-20],[0,32]],
	"j":[[6,17,6,-24,4,-31,-2,-35,-10,-35,-14,-33],[6,32]],
	"m":[[-26,20,-26,-20],[-26,7,-21,16,-14,20,-7,19,-2,14,0,7,0,-20],[0,7,5,16,12,20,19,19,24,14,26,7,26,-20]],
	"n":[[-16,20,-16,-20],[-16,6,-11,15,-4,19,5,20,12,17,16,10,16,-20]],
	"o":[CURVE],
	"p":[[-18,20,-18,-35],CURVE],
	"r":[[-12,20,-12,-20],[-12,5,-8,13,-2,18,6,20,13,19]],
	"s":[[14,16,7,19,-3,20,-11,18,-15,12,-14,6,-9,3,9,-3,15,-8,15,-13,11,-18,4,-20,-6,-19,-15,-15]],
	"t":[[-5,30,-5,-11,-3,-17,2,-20,8,-20,14,-18],[-16,15,11,15]],
	"u":[[16,20,16,-20],[16,-6,11,-15,4,-19,-5,-20,-12,-17,-16,-10,-16,20]],
	"v":[[-18,20,0,-20,18,20]],
	"w":[[-27,20,-15,-20,0,11,15,-20,27,20]],
	"z":[[-16,20,16,20,-16,-20,16,-20]]
}
var labels:={}
var anchors:={}
var actor_slot:=-1
var miniature:=false
var pieces:=0
var livery:Array=PALETTES[0]

func clear_parts() -> void:
	reset()
	labels.clear()
	anchors.clear()
	actor_slot=-1
	miniature=false
	pieces=0

func joint(key:String,local:=Vector3.ZERO,amount:float=0.0) -> void:
	moving(Motion.TOY,local,amount)
	labels[motion]=[key,actor_slot,pose.basis,pose.basis.inverse()]

func hinge(key:String,point:=Vector3.ZERO,bias:float=0.0) -> void:
	# 缩小后坐进车厢的纪念玩具跟随整节车，不再重复创建内部关节。
	if not miniature:joint(key,point,bias)

func latch() -> void:
	if not miniature:fixed()

func anchor(tag:String,p:=Vector3.ZERO) -> void:
	anchors[tag]=[motion,pose*p]

func projected(tag:String) -> Vector2:
	if not anchors.has(tag):return Layout.point(tag)
	var link:Array=anchors[tag]
	return Layout.project(_transforms[link[0]]*link[1])

func lettering(key:String,c:int) -> void:
	if not SCRIPT.has(key):return
	for stroke in SCRIPT[key]:
		var past:=Vector3.ZERO
		for n in range(0,stroke.size(),2):
			var p:=v(stroke[n],stroke[n+1])
			if n>0:rod(past,p,4.9,c)
			bead(p,5.9 if stroke.size()==2 else 4.9,c,0.34)
			past=p

func colored_button(p:Vector3,r:float,tint:int) -> void:
	coin(p,r,r*.23,tint)
	coin(p+v(0,0,r*.21),r*.61,r*.13,GLAZE)
	star(p+v(0,0,r*.38),r*.44,tint,Basis.IDENTITY)

func spritz(p:Vector3,size:float) -> void:
	egg(p,size*.77,size,size*.72,SKY)
	cone(p+v(0,size*.76),size*.63,size*.68,size*.59,SKY)
	egg(p+v(-size*.33,size*.17,size*.56),size*.2,size*.34,size*.15,GLAZE)

func bubble(p:Vector3,r:float,color:int=SKY) -> void:
	bead(p,r,color,0.94)
	egg(p+v(-r*.29,r*.4,r*.79),r*.23,r*.14,r*.14,GLAZE,roll(.44),1.0)

func sparkle(p:Vector3,size:float,tint:int=GOLD) -> void:
	for a in [0.0,PI*.5]:
		egg(p,size*.22,size,size*.23,tint,roll(a),1.0)

func twig(p:Vector3,size:float,color:int) -> void:
	begin(p,Basis.IDENTITY,size)
	for s in [-1,1]:
		egg(v(9*s,9),14,6,7.5,color,roll(s*.58))
		rod(v(0,2,5),v(13*s,12,5),1.0,LEAF)
	end()

func token(p:Vector3,k:float=1.0) -> void:
	begin(p,Basis.IDENTITY,k)
	star(v(0,0),27,GOLD,Basis.IDENTITY)
	star(v(0,0,5),22,LEMON,Basis.IDENTITY,1.0)
	merry(v(0,1,11),5.1)
	end()

func painted_heart(p:Vector3,s:float,c:int) -> void:
	heart(p,s,c)
	bead(p+v(-s*.4,s*.35,s*.34),s*.13,MILK)
