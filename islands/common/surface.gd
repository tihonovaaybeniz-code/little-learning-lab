extends Node2D
## 所有玩法共用 1280×720 坐标，触点换算和安全边距只由主场景决定。
const ink:=Color("#603D35")
const cream:=Color("#FFF7E3")
var accent:=Color("#F26161")
var font:Font=preload("res://common/fonts/LXGW975YuanSC-700W.ttf")
var _tiles:Dictionary={}
var _pics:Dictionary={}
var _measure:Dictionary={}

func label(text:String,center:Vector2,size:int=32,color:Color=ink,max_width:float=0.0) -> void:
	if text.is_empty() or size<1:return
	var key:=[text,size]
	if not _measure.has(key):
		if _measure.size()>640:_measure.clear()
		_measure[key]=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var w:float=_measure[key]
	if max_width>0.0 and w>max_width:
		size=maxi(1,floori(size*max_width/w))
		w=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var baseline:=(font.get_ascent(size)-font.get_descent(size))*.5
	draw_string(font,center+Vector2(-w*.5,baseline),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _round_panel(r:Rect2,fill:Color,radius:float,border:Color,edge:float) -> void:
	if r.size.x<=0.0 or r.size.y<=0.0:return
	var cr:=maxi(0,roundi(minf(minf(r.size.x,r.size.y)*.5,radius)))
	var width:=maxi(0,roundi(edge))
	var key:=[fill.to_rgba32(),cr,border.to_rgba32(),width]
	if not _tiles.has(key):
		if _tiles.size()>448:_tiles.clear()
		var s:=StyleBoxFlat.new()
		s.bg_color=fill
		s.border_color=border
		s.set_border_width_all(width)
		s.set_corner_radius_all(cr)
		s.corner_detail=clampi(cr/3,6,18)
		s.anti_aliasing=true
		s.anti_aliasing_size=1.0
		_tiles[key]=s
	draw_style_box(_tiles[key],r)

func plate(rect:Rect2,fill:Color,radius:float=28.0,depth:float=6.0,border:Color=Color.WHITE,edge:float=3.0) -> void:
	if depth>0.0:
		var foot:=rect
		foot.position.y+=depth+3.0
		_round_panel(foot,Color(.24,.10,.09,.14*fill.a),radius,Color.TRANSPARENT,0)
		foot.position.y-=3.0
		var shade:=fill.lerp(Color(.46,.23,.12,fill.a),.31)
		_round_panel(foot,shade,radius,shade,0)
	_round_panel(rect,fill,radius,border,edge)

func pill(rect:Rect2,text:String,fill:Color,size:int=30,fg:Color=Color.WHITE) -> void:
	var radius:=rect.size.y*.5
	plate(rect,fill,radius,clampf(rect.size.y*.087,3,8),Color(1,1,1,.92),3)
	if rect.size.y>=38.0:
		var glint:=Rect2(rect.position+Vector2(11,6),Vector2(rect.size.x-22,rect.size.y*.33))
		_round_panel(glint,Color(1,1,1,.13),radius,Color.TRANSPARENT,0)
	var center:=rect.get_center()
	if fg.get_luminance()>.72:
		label(text,center+Vector2(0,2.3),size,Color(.37,.15,.08,.27),rect.size.x-22)
	label(text,center,size,fg,rect.size.x-22)

func pic(texture_path:String,rect:Rect2,tint:Color=Color.WHITE) -> void:
	if not _pics.has(texture_path):
		if _pics.size()>144:_pics.clear()
		_pics[texture_path]=load(texture_path) if ResourceLoader.exists(texture_path) else null
	var item:Texture2D=_pics[texture_path]
	if item==null:return
	var ratio:=rect.size/item.get_size()
	var fitted:=item.get_size()*minf(ratio.x,ratio.y)
	draw_texture_rect(item,Rect2(rect.get_center()-.5*fitted,fitted),false,tint)

func star(center:Vector2,radius:float,color:Color) -> void:
	# 粒子消失前，小于一个像素的顶点可能重叠，无法安全地划分三角形。
	if not is_finite(radius) or radius<.75:return
	var points:=PackedVector2Array()
	for i in 10:
		var pos:=center+Vector2.from_angle(-PI*.5+i*PI*.2)*radius*(1.0 if i%2==0 else .51)
		points.append(pos)
	draw_colored_polygon(points,color)
	if radius>6:
		points.append(points[0])
		draw_polyline(points,color,maxf(1.1,radius*.11),true)
		for i in range(0,10,2):draw_circle(points[i],radius*.055,color)
