extends "res://common/surface.gd"
## 翻书和听故事可以独立使用。上排给整句字幕，下排只放三种儿童动作。
const PREV:=Rect2(24,545,172,118)
const NEXT:=Rect2(1084,545,172,118)
const WORDS:=Rect2(210,526,860,101)
const REPLAY:=Rect2(219,637,251,66)
const LISTEN:=Rect2(496,637,288,66)
const HELP:=Rect2(810,637,251,66)
const AUDIO:="res://common/pins/1f50a.png"
const BOOK:="res://common/pins/1f4d6.png"
const HONEY:=Color("#FFD88A")
const MINT:=Color("#B0EFD5")
const INK_BLUE:=Color("#3E5774")
const TANGERINE:=Color("#DC5F43")
var source

func hit(p:Vector2) -> String:
	if PREV.has_point(p) and source.page>0:return "prev"
	if NEXT.has_point(p):return "next"
	if WORDS.has_point(p):return "words"
	if REPLAY.has_point(p):return "replay"
	if LISTEN.has_point(p):return "listen"
	if HELP.has_point(p):return "help"
	return ""

func _offset(id:String) -> Vector2:
	return Vector2(0,4) if source.down==id else Vector2.ZERO

func _pad(id:String,r:Rect2,tint:Color,radius:float) -> Vector2:
	var push:=_offset(id)
	plate(Rect2(r.position+push,r.size),tint,radius,6-push.y)
	return r.get_center()+push

func _icon(path:String,center:Vector2,width:float) -> void:
	pic(path,Rect2(center-Vector2.ONE*width*.5,Vector2.ONE*width))

func _arrow(c:Vector2,dir:float,tint:Color) -> void:
	var a:=c+Vector2(-12*dir,-14)
	var b:=c+Vector2(9*dir,0)
	var d:=c+Vector2(-12*dir,14)
	draw_polyline(PackedVector2Array([a,b,d]),tint,10,true)
	for p in [a,b,d]:draw_circle(p,5,tint,true,-1,true)

func _flip(id:String,rect:Rect2,title:String,dir:float,tint:Color) -> void:
	var p:=_pad(id,rect,tint,45)
	if dir>0 and source.page==2:
		_icon(BOOK,p-Vector2(0,21),52)
	else:
		var wiggle:=3*sin(source.elapsed*4.0) if source.motion and source.show_after() and dir>0 else 0.0
		_arrow(p+Vector2(wiggle,-20),dir,ink)
	label(title,p+Vector2(0,23),30,ink,rect.size.x-24)

func _caption() -> void:
	var c:=_pad("words",WORDS,Color("#FFFBEC"),37)
	var d:Dictionary=source.script_data()
	var after:bool=source.show_after()
	var zh:String=d.after if after else d.caption
	var en:String=d.get("en_after" if after else "en","")
	var q:=c-Vector2(374,0)
	var pulse:=sin(source.elapsed*6.0)*2.0 if source.speaking() and source.motion else 0.0
	draw_circle(q,35+pulse,Color("#FFE7B2"),true,-1,true)
	_icon(AUDIO,q,50)
	if not source.hub.user.pref.voice:
		draw_line(q-Vector2(18,18),q+Vector2(18,18),TANGERINE,5,true)
	if en=="":
		label(zh,c+Vector2(30,0),34,ink,717)
	else:
		label(en,c+Vector2(30,-21),36,INK_BLUE,726)
		label(zh,c+Vector2(30,21),26,ink,717)

func _buttons() -> void:
	var at:=_pad("replay",REPLAY,Color("#FFE5D7"),32)
	var r:=at-Vector2(83,0)
	draw_arc(r,15,-PI*.35,PI*1.24,34,TANGERINE,6,true)
	draw_colored_polygon(PackedVector2Array([r+Vector2(-16,-20),r+Vector2(-4,-8),r+Vector2(-21,-4)]),TANGERINE)
	label("按住重玩",at+Vector2(24,0),26,ink,162)
	if source.hold>0:
		draw_arc(r,25,-PI*.5,-PI*.5+TAU*source.hold,43,Color("#25916C"),6,true)
	elif source.replay_hint>0:
		var sweep:float=0.22+0.68*(clampf(1.0-source.replay_hint,0.0,1.0) if source.motion else 0.72)
		var alpha:float=minf(1.0,source.replay_hint*1.6)
		draw_arc(r,25,-PI*.5,-PI*.5+TAU*sweep,43,Color("#E6923B",alpha),5.5,true)
	at=_pad("listen",LISTEN,Color("#D7EFF7") if not source.listening else MINT,32)
	r=at-Vector2(95,0)
	if source.listening:
		for i in [-1,1]:draw_line(r+Vector2(i*7,-12),r+Vector2(i*7,12),INK_BLUE,8,true)
	else:
		draw_colored_polygon(PackedVector2Array([r+Vector2(-9,-14),r+Vector2(16,0),r+Vector2(-9,14)]),INK_BLUE)
	label("自己翻页" if source.listening else ("从头听" if source.hub.user.pref.voice else "自动翻页"),at+Vector2(23,0),27,INK_BLUE,186)
	at=_pad("help",HELP,Color("#FFF3BF"),32)
	r=at-Vector2(80,0)
	draw_circle(r,19,Color("#FFBB4A"),true,-1,true)
	label("?",r,31,ink,32)
	label("帮帮我" if not source.complete() else "听结尾",at+Vector2(21,0),27,ink,160)

func _draw() -> void:
	if not is_instance_valid(source) or source.turning():return
	if source.page>0:_flip("prev",PREV,"上一页",-1.0,cream)
	_flip("next",NEXT,"合上书" if source.page==2 else "下一页",1.0,MINT if source.show_after() else HONEY)
	_caption()
	_buttons()
