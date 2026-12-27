extends RefCounted
## 颜料落定后玩具回应一下。按实际指路的方向、弯曲和路程决定起势，摆动有衰减，
## 不轮播，不占用触摸。正交相机绕釉面深度 18 的支点旋转，前景笔迹与同一个平面对齐。
const Ink = preload("res://paint/coach/ink.gd")
const Examples = preload("res://paint/coach/examples.gd")
const PIVOT := Vector3(0,0,18)
# 轴、回摆次数、横移、抬起、正面转角、倾角。每行是一件玩具自己的力道。
const ACTION := [
	[0,2, 0,12,.020,.11], # 点点跳两下
	[1,1,12, 5,.038,.13], # 风推着走
	[1,1, 0, 0,.010,.23], # 小窗掀开
	[0,1, 3, 4,.064,.12], # 果子滚动
	[1,1, 4, 7,.024,.17], # 扇面打开
	[1,2, 4, 3,.038,.10], # 抖抖毛
	[1,2, 6, 0,.022,.16], # 布带抖开
	[1,2, 1, 7,.013,.21], # 双翅颤动
	[0,1, 8,13,.046,.15], # 向远处飞
	[1,1, 2, 0,.058,.17], # 换季的风
	[1,1,14, 3,.024,.08], # 车船起步
	[0,2, 0,12,.018,.16], # 鼓点回弹
	[1,1, 3, 3,.054,.15], # 裙摆轻旋
	[0,1, 0,-7,.008,.11], # 屋顶落座
	[1,1, 6, 2,.062,.09], # 灯轻晃
	[0,1, 0, 5,.022,.17], # 点点头
	[1,2, 0, 3,.094,.08], # 发条转起来
	[0,1, 0, 5,.018,.09], # 轻轻呼吸
	[1,1, 4, 0,.014,.20], # 故事翻页
	[0,2,-7, 4,.032,.12]  # 机器吐气
]
var active:=false
var angle:=0.0
var scale:=Vector2.ONE
var offset:=Vector2.ZERO
var transform:=Transform3D.IDENTITY
var _yaw:=false
var _push:=Vector2.ZERO
var _turn:=0.0
var _lean:=0.0
var _times:=1.0
var _length:=1.0
var _elapsed:=0.0
var _next:=0.0

func begin(world: int,path: PackedVector2Array) -> void:
	reset()
	var route:=Examples.route(world,path)
	var row: Array=ACTION[world]
	var v:=route[-1]-route[0]
	var sign_:= -1.0 if (v.x if absf(v.x)>8 else v.y)<0 else 1.0
	var reach:=Ink.along(route)
	var force:=clampf(.57+reach/565,.6,1.0)
	_times=row[1]
	_yaw=row[0]==1
	_turn=row[4]*force*sign_
	_lean=row[5]*force*(sign_ if _yaw else 1.0)
	_push=Vector2(row[2]*sign_,-row[3])*force
	_length=clampf(.52+.115*_times+reach*.00035,.60,.88)
	_elapsed=0.0
	_next=0.0
	active=true

func advance(dt: float) -> bool:
	if not active:return false
	_elapsed+=dt
	if _elapsed>=_length:
		reset()
		return true
	if _elapsed<_next:return false
	_next=_elapsed+.032
	var t:=_elapsed/_length
	var wave:=sin(t*TAU*_times)*(1.0-t)
	var tilt:=_lean*wave
	angle=_turn*wave
	offset=Vector2(_push.x*wave,_push.y*absf(wave))
	scale=Vector2(cos(tilt),1.0) if _yaw else Vector2(1.0,cos(tilt))
	var basis:=Basis(Vector3.BACK,-angle)*Basis(Vector3.UP if _yaw else Vector3.RIGHT,tilt)
	transform=Transform3D(basis,PIVOT-basis*PIVOT+Vector3(offset.x,-offset.y,0))
	return true

func reset() -> void:
	active=false
	angle=0.0
	scale=Vector2.ONE
	offset=Vector2.ZERO
	transform=Transform3D.IDENTITY
