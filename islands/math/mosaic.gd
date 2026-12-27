extends RefCounted
## 积木成品的软陶切片。几何尺寸同时定义影子、成品和匹配条件，相同形状允许互换。
const RECIPES := [
	[
		["triangle",0,-105,302,127,0],
		["square",-71,30,136,136,2],
		["square",71,30,136,136,2],
		["square",0,123,278,40,5],
		["arch",0,52,76,92,1],
	],
	[
		["hull",0,110,364,98,0],
		["square",0,-53,26,220,5],
		["sail",-89,-32,144,172,2],
		["sail",89,-32,144,172,1,0,true],
		["sail",62,-141,89,37,0,0,true],
	],
	[
		["triangle",0,-131,118,81,3],
		["triangle",0,-41,186,92,3],
		["triangle",0,62,259,105,3],
		["square",0,143,61,48,5],
	],
	[
		["triangle",0,-127,136,88,0],
		["square",0,9,128,176,1],
		["sail",-116,38,96,117,0],
		["sail",116,38,96,117,0,0,true],
		["triangle",0,135,87,66,2,180],
		["round",0,-13,77,77,2],
	],
	[
		["square",-128,-40,166,166,1],
		["square",-128,-138,184,21,0],
		["square",80,-9,249,104,2],
		["square",147,-106,59,85,5],
		["square",0,68,447,45,0],
		["round",-139,133,82,82,4],
		["round",0,133,82,82,4],
		["round",139,133,82,82,4],
	],
	[
		["square",-175,54,114,201,1],
		["square",175,54,114,201,1],
		["triangle",-175,-102,146,100,4],
		["triangle",175,-102,146,100,4],
		["square",0,87,225,136,2],
		["square",0,-36,128,100,3],
		["triangle",0,-123,166,65,0],
		["arch",0,102,81,103,5],
	],
]

static func layouts(stage:int) -> Array:
	var out:=[]
	for item in RECIPES[stage]:
		var rotation:float=deg_to_rad(item[6]) if item.size()>6 else 0.0
		var flip:bool=item.size()>7 and item[7]
		var big:float=maxf(item[3],item[4])
		var factor:float=clampf(estimate(stage,big),.19,1.36)
		var sample:Dictionary={"kind":item[0],"w":maxf(item[3]*factor,19),"h":maxf(item[4]*factor,19),"hue":item[5],"angle":rotation,"flip":flip}
		out.append({"sample":sample,"kind":item[0],"pos":Vector2(640+item[1],307+item[2]),"w":float(item[3]),
			"h":float(item[4]),"hue":item[5],"angle":rotation,"flip":flip,
			"code":"%s_%d_%d_%d_%d" % [item[0],item[3],item[4],roundi(rad_to_deg(rotation)),int(flip)]})
	return out


static func estimate(stage:int,big:float) -> float:
	if stage==2:return 113.0/259.0
	return lerpf(64.0,111.0,clampf((big-36.0)/181.0,0,1))/big
# 长条、船帆和三角形的有效区域随真实外形变化。先反向旋转和翻转，再在局部坐标内判断。
static func inside(info:Dictionary,at:Vector2,padding:float=13.0) -> bool:
	var local:Vector2=(at-info.pos).rotated(-float(info.angle))
	if info.flip:local.x=-local.x
	var x:float=local.x/(info.w*.5+padding)
	var y:float=local.y/(info.h*.5+padding)
	if absf(x)>1.0 or absf(y)>1.0:return false
	match info.kind:
		"round":return x*x+y*y<=1.0
		"triangle":return absf(x)<=(y+1.0)*.5+.10
		"sail":return x+y>=-.15
		"hull":return absf(x)<=1.02-.19*(y+1.0)
		"arch":
			if local.y>=-info.h*.5+info.w*.5:return true
			return local.distance_to(Vector2(0,-info.h*.5+info.w*.5))<=info.w*.5+padding
	return true
