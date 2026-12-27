extends Control

const UI=preload("res://src/ui.gd")
const Doll=preload("res://src/cast.gd")
const GROUPS=["礼服","发饰","发色","胸针"]
const CHOICES=[["薄荷风铃","草莓花瓣","夜空星河","向日葵","海浪邮差","庆典花语"],["雏菊","小圆帽","蝴蝶结","花环","小皇冠"],["栗子","葡萄","蜂蜜","蓝莓"],["花朵","蝴蝶"]]
const LABELS=["dress","hat","color","butterfly"]
const CAP_ICONS=["flower","hat","bow","garland","crown"]
signal confirm
signal cancel
signal voice(key: String)
signal changed

var book
var girl
var category:=0
var shelf: Control
var message: Label
var swirling:=false

func setup(trip,tab:=0) -> void:
	book=trip
	book.begin_try()
	category=tab
	mouse_filter=MOUSE_FILTER_IGNORE
	girl=Doll.new()
	UI.place(girl,Rect2(102,28,551,651))
	add_child(girl)
	girl.setup("courier",book.preview.look,book.settings.calm,1.45)
	girl.look=.08
	girl.make_turnable()
	UI.button(self,Rect2(231,681,278,96),"转个身","switch",func():girl.turn(),UI.PAPER,"Spin",32)
	UI.circle(self,"back",Vector2(72,69),func():cancel.emit(),UI.PAPER,"CancelLook")
	UI.panel(self,Rect2(639,43,745,731),Color("fff3e7"),54,Color("fffdf6"),7,16)
	UI.icon(self,"bow",Vector2(1011,57),96)
	UI.label(self,"我的小衣橱",Rect2(789,80,450,72),48,UI.INK,HORIZONTAL_ALIGNMENT_CENTER,true)
	message=UI.label(self,"",Rect2(690,584,634,61),30)
	UI.button(self,Rect2(697,649,243,94),"穿回原样","repeat",_undo,UI.PAPER,"Undo",28)
	UI.button(self,Rect2(967,641,347,107),"选好啦","check",_ok,UI.GOLD,"AcceptLook",38)
	_draw_shelf()
	girl.hello()

func _draw_shelf() -> void:
	if is_instance_valid(shelf):
		remove_child(shelf);shelf.queue_free()
	shelf=Control.new()
	shelf.size=size
	shelf.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(shelf)
	for i in 4:
		var fill=UI.PINK if i==category else Color("fffcf6")
		UI.button(shelf,Rect2(666+174*i,165,166,94),GROUPS[i],LABELS[i],_tab.bind(i),fill,"Tab"+str(i),28)
	var opts:Array=CHOICES[category]
	var col=3 if opts.size()>4 else 2
	for i in opts.size():
		var w:=198. if col==3 else 277.
		var h:=144. if category!=3 else 265.
		var mid:float=1011.+(float(i%col)-(col-1)*.5)*(w+17.)
		var r:=Rect2(mid-w*.5,270+(h+15)*int(i/col),w,h)
		var b=UI.key(shelf,r,"Pick"+str(i),_select.bind(i))
		var selected:bool=i==book.preview.look[category]
		var owned:bool=book.available(category,i)
		var tint:Color=[Doll.DRESS[i] if category==0 else UI.MINT,UI.LILAC,Doll.HAIR[i] if category==2 else UI.MINT,UI.PINK][category]
		var tile=UI.panel(b,Rect2(Vector2.ZERO,r.size),tint.lightened(.69) if owned else Color("ebdfde"),30,UI.PINK if selected else Color("fffcf6"),6,6)
		var tag:String="outfit"+str(i)
		if category==1:tag=CAP_ICONS[i]
		if category==2:tag="color"
		if category==3:tag=["flower","butterfly"][i]
		var center=Vector2(w*.5,h*.39)
		if category==3:center.y+=4.
		if category==2:
			UI.panel(tile,Rect2(center-Vector2(50,39),Vector2(100,78)),tint,39,Color.WHITE,5,4)
			UI.icon(tile,"spark",center+Vector2(26,-9),40)
		else:
			UI.icon(tile,tag,center,148 if category==3 else 99)
			if category==0:
				UI.panel(tile,Rect2(13,15,31,31),tint,16,Color.WHITE,3,3)
		if selected:UI.icon(tile,"check",Vector2(w-28,26),49)
		if not owned:
			UI.icon(tile,"lock",Vector2(w-30,28),46)
			tile.modulate.a=.73
		UI.label(tile,opts[i],Rect2(7,h-48,w-14,43) if category!=3 else Rect2(7,h-84,w-14,50),28,UI.INK)
		if category==3:UI.label(tile,"花朵开路" if i==0 else "蝴蝶带路",Rect2(7,h-42,w-14,34),20,Color("914465"))
	message.text=["穿自己喜欢的，哪件都可以","换一顶发饰试试吧","试试别的头发颜色","两枚胸针都能帮上忙"][category]

func _select(i:int) -> void:
	if not book.change(category,i):
		var n=[book.OUTFITS,book.HATS][category][i]
		message.text="送完第 %d 封信后打开"%n
		voice.emit("notyet")
		return
	girl.apply(book.preview.look)
	if not book.settings.calm:girl.hello()
	_draw_shelf()
	if category==3:voice.emit("badge1" if i==0 else "badge2")
	UI.gleam(self,Vector2(396,377),6,172.)
	changed.emit()

func _tab(i:int) -> void:
	category=i
	_draw_shelf()
	voice.emit(["coat","hair","haircolor","brooch"][i])

func _undo() -> void:
	book.begin_try()
	girl.apply(book.preview.look)
	girl.angle=0
	_draw_shelf()
	changed.emit()

func _ok() -> void:
	book.commit_try()
	confirm.emit()
