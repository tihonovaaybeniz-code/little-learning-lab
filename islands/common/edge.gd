extends RefCounted
## 公共顶底栏与贴边翻页键的手机/平板外沿触控白名单。
## 只扩大命中判定，不改 1280×720 视觉排版，不覆盖弹层与保护操作，也不做全屏夹取。
const SIZE:=Vector2(1280,720)
const TOP_PAD:=28.0
const BOTTOM_PAD:=28.0
const SIDE_PAD:=28.0
const TOP:=1
const BOTTOM:=2
const LEFT:=4
const RIGHT:=8

# 仅在无弹层时生效；严格限定每个公共房间内明确贴边的非破坏性顶/底/侧栏控件。
# 弹层（退出、离开、放弃保存、授权、设置开关、换旅伴等）与心愿灯/课堂内部底栏一律不在此表内。
const WHITELIST:={
	"home":{
		"book":TOP|LEFT,
		"compass":LEFT,
		"companions":TOP,
		"settings":TOP|RIGHT
	},
	"island":{
		"back":TOP|LEFT,
		"tale":TOP,
		"wish":TOP,
		"pages":TOP,
		"settings":TOP|RIGHT,
		"left":LEFT,
		"right":RIGHT,
		"coach":BOTTOM,
		"outing":BOTTOM
	},
	"atlas":{
		"back":TOP|LEFT,
		"home":TOP|RIGHT,
		"left":LEFT,
		"right":RIGHT,
		"lantern":BOTTOM,
		"invention":BOTTOM,
		"voyage":BOTTOM
	},
	"collection":{
		"back":TOP|LEFT,
		"family":TOP,
		"stamps":TOP|RIGHT,
		"left":LEFT,
		"right":RIGHT,
		"outfit":BOTTOM,
		"town":BOTTOM,
		"visit":BOTTOM
	},
	"lesson":{
		"back":TOP|LEFT,
		"hint_alt":TOP,
		"echo":TOP,
		"hint":TOP,
		"settings":TOP|RIGHT
	},
	"village":{
		"back":TOP|LEFT,
		"hint_alt":TOP,
		"echo":TOP,
		"hint":TOP,
		"settings":TOP|RIGHT
	}
}

static func mask(room:String,modal:String,tag:String) -> int:
	if not modal.is_empty():return 0
	var table:Dictionary=WHITELIST.get(room,{})
	return int(table.get(tag,0))

static func expand(rect:Rect2,bounds:Rect2,flags:int) -> Rect2:
	if flags==0:return rect
	var x0:=rect.position.x
	var y0:=rect.position.y
	var x1:=rect.end.x
	var y1:=rect.end.y
	if (flags&TOP)!=0:
		# 顶栏贴边按钮向上外延至 max(bounds.position.y, -28)，为状态栏与系统下拉保留外沿余量。
		y0=minf(y0,maxf(bounds.position.y,-TOP_PAD))
	if (flags&BOTTOM)!=0:
		# 底栏按钮向下外延至 min(bounds.end.y, 748)，保持横向间距防串触。
		y1=maxf(y1,minf(bounds.end.y,SIZE.y+BOTTOM_PAD))
	if (flags&LEFT)!=0:
		# 仅贴最左外沿的公共控件向左温和外延，避免 20:9 宽屏全屏夹取。
		x0=minf(x0,maxf(bounds.position.x,-SIDE_PAD))
	if (flags&RIGHT)!=0:
		# 仅贴最右外沿的公共控件向右温和外延，保留宽屏外侧握持缓冲。
		x1=maxf(x1,minf(bounds.end.x,SIZE.x+SIDE_PAD))
	return Rect2(x0,y0,x1-x0,y1-y0)

static func contains(rect:Rect2,p:Vector2,flags:int) -> bool:
	if flags==0:return rect.has_point(p)
	# 已外延的底边与右边包含外沿临界点（如 y=748、x=1308），使上下左右边界对称；
	# 未外延的内侧边保持 Rect2 原有半开区间语义，不侵入相邻控件。
	var in_x:=(p.x>=rect.position.x) and (p.x<=rect.end.x if (flags&RIGHT)!=0 else p.x<rect.end.x)
	var in_y:=(p.y>=rect.position.y) and (p.y<=rect.end.y if (flags&BOTTOM)!=0 else p.y<rect.end.y)
	return in_x and in_y

static func release_box(rect:Rect2,pad:float,flags:int) -> Rect2:
	# 仅对未外延的内侧方向保留既有松手余量；已外延方向以白名单上限为硬界。
	var x0:=rect.position.x-(0.0 if (flags&LEFT)!=0 else pad)
	var y0:=rect.position.y-(0.0 if (flags&TOP)!=0 else pad)
	var x1:=rect.end.x+(0.0 if (flags&RIGHT)!=0 else pad)
	var y1:=rect.end.y+(0.0 if (flags&BOTTOM)!=0 else pad)
	return Rect2(x0,y0,x1-x0,y1-y0)
