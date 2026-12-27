extends "res://english/outing/island.gd"
## 一份路线状态装配一座小镇。手指可操作的实体、藏品柜和落在包里的缩小实物都使用同一套模具。
const SLOT_SIZE:=1.29
const POUCH:=Vector2(215,645)
const PRIZE:=Vector2(640,352)
var state_page:=""
var built_event:={}
var belongs:={}
var stages:=[]
var block_group:=[]
var piece_group:=[]
var journey:=[]
var drag_from:=Vector2.ZERO
var dragged:=""

func compose(g) -> void:
	reset()
	labels.clear()
	belongs.clear()
	stages.clear()
	journey.clear()
	block_group.clear()
	piece_group.clear()
	dragged=g.gesture.motion if g.gesture.held else ""
	drag_from=g.gesture.finger if dragged!="" else Vector2.ZERO
	state_page=g.page
	model=g.trail
	opened=model.opened
	built_event=g.event.duplicate(true)
	colors_for(g.cabinet if state_page=="album" else model.island)
	if state_page=="street":
		town()
		for n in 12:_exhibit(n)
		_satchel()
		if g.motion and not built_event.is_empty() and g.age<1.18:
			_animation_parts()
	elif state_page=="album":
		_collection(g)
	elif state_page=="recap":
		_recap_scene(g.recap)
	else:
		_treasure()
	# 预处理一次父子关系。每帧只对活动部件应用关节变换。
	for i in range(1,groups.size()):
		var tag:Array=labels.get(i,[])
		if not tag.is_empty() and tag[0] in ["block","piece","cargo","prize"]:
			belongs[i]=int(tag[1])
		else:belongs[i]=belongs.get(groups[i].parent,-1)

func _exhibit(n:int) -> void:
	var p:=Orbit.plinth(n)
	var site:Dictionary=model.sites[n]
	var center:=Orbit.anchor(n)
	var b:=Orbit.yaw_for(n)
	clip("block",p,n)
	block_group.append(motion)
	begin(p,b)
	var street:int=STREETS[floori(n/3.0)]
	var tint:=GOLD if site.used else street
	shade(v(0,-7),91,79,0.33)
	disk(v(0,-3),76,6,66,mix_color(tint,HAZEL,0.27))
	disk(v(0,1),78,5,68,tint)
	disk(v(0,5.8),75,4.5,65,CREAM)
	disk(v(0,9),68,2,58,GLAZE if not site.item.is_empty() else MERINGUE)
	if not site.item.is_empty():
		shade(v(0,11.6),60,46,0.33)
	elif site.used:
		# 被收走的物件在原处留下一枚浅金色的印记。
		star(v(0,12.3),25,GOLD,tilt(-PI*0.5))
		star(v(0,14.3),15,MERINGUE,tilt(-PI*0.5))
	if site.used and not site.item.is_empty():
		coin(v(0,2,65),10,3,GOLD,tilt(-0.24))
		star(v(0,2,68),7.6,IVORY,tilt(-0.24))
	end()
	# 模具中心在触点。高度不同的玩具由相同的石台承托，不在转动途中对屏幕反推贴图。
	begin(center,b*tilt(-0.13),SLOT_SIZE)
	_found_base(site)
	clip("piece",Vector3.ZERO,n)
	piece_group.append(motion)
	if site.item!="":
		var token:String="basket" if site.effect=="fill" else site.item
		sculpt(token,n)
		if token=="palette" and model.paint!="":_mixture()
		if not site.cargo.is_empty():_attached(n,site)
		if site.effect.length()==1 and site.effect in STROKES:
			# 已找到字母的实物保留原造型，旁边挂上小金牌。
			if token in ["sun","water","fish"]:
				for i in 5:
					var burst:=v((i-2)*8,18,9)
					clip("little_burst",burst,i-2)
					if token=="sun":star(burst,9,LEMON,Basis.IDENTITY,1)
					else:egg(burst,5,8,5,SKY,roll((2-i)*0.38))
					fixed()
			begin(v(34,34,21),Basis.IDENTITY,0.4)
			letter_key(site.effect)
			end()
	fixed()
	end()
	fixed()

func _found_base(site:Dictionary) -> void:
	if site.effect!="found" or site.initial in ["crate","hamper"]:return
	# 掀开盖子时仍保留一个小小的底座。空盒、椅子和桌子使孩子记住宝物原来藏在哪里。
	match site.initial:
		"basket","box","nest","lunchbox","ball_in":
			begin(v(0,-37,-16),Basis.from_scale(v(1,0.43,1)),0.92)
			if site.initial=="nest":nature("nest")
			elif site.initial=="basket":_woven(false)
			else:_case("crate",-1)
			end()
		"ball_on","ball_under":
			begin(v(-28,-17,-25),yaw(-0.23),0.61)
			_hide_ball("chair" if site.initial=="ball_on" else "desk")
			end()
		"tree","vine","log","flower","rock","blanket":
			begin(v(-32,-24,-18),roll(0.29),0.45)
			sculpt(site.initial)
			end()

func _mixture() -> void:
	coin(v(5,4,24),21,3,MERINGUE)
	coin(v(5,4,27),18,3,HUES[model.paint])
	egg(v(0,11,30),5.4,3,2.6,GLAZE,roll(0.41))

func _attached(n:int,site:Dictionary) -> void:
	var object:String=site.cargo[0]
	clip("cargo",Vector3.ZERO,n)
	match site.item:
		"nest":_small(object,v(-1,16,2),0.58)
		"lily":_small(object,v(9,16,-2),0.61)
		"pond":_small(object,v(0,6,4),0.65)
		"ramp":
			var x:=20.0 if site.effect=="go" else -21.0
			_small(object,v(x,19-0.51*x),0.54,roll(-0.46))
		"cart":_small(object,v(2,26,0),0.55)
		"scale":_small(object,v(0,44,3),0.53,roll(-0.16))
		"basket","hamper":
			if site.cargo.size()>1:
				_small(site.cargo[0],v(-16,22,8),0.46,roll(0.08))
				_small(site.cargo[1],v(16,22,12),0.43,roll(-0.11))
			else:_small(object,v(0,24,9),0.55)
		"snowman":
			match object:
				"red_scarf":_wrap()
				"coat":
					begin(v(0,-24,6),Basis.from_scale(v(0.91,0.70,1.15)))
					accessory("coat")
					end()
				"cap":_small(object,v(0,38,0),0.68,roll(-0.07))
		"bunny":_small(object,v(22,-12,31),0.52,roll(-0.19))
		"bear":
			if object=="red_scarf":_wrap()
			else:_small(object,v(6,-16,27),0.50,roll(0.12))
		"castle":
			for i in int(model.shell_count):
				var x:float=(i-0.5*(model.shell_count-1))*21.3
				_small(model.shells,v(x,-26+0.006*x*x,31),0.255,roll(0.009*x))
		"gate":
			if not model.opened:_small(object,v(0,-22,21),0.41)
		"boat","door","moon":
			if site.effect in ["sail","letters","sky"]:
				var total:int=site.cargo.size()
				for j in total:
					var dx:float=(j-0.5*(total-1))*32
					var high:=34.0 if site.effect=="sky" else -24.0
					_small(site.cargo[j],v(dx,high-0.006*dx*dx,35),0.36)
	fixed()

func _wrap() -> void:
	egg(v(0,-7,7),26,7.3,20,RUBY)
	egg(v(0,-4,7),24,5.4,20,CHERRY)
	box(v(14,-19,20),6.9,14,5,RUBY,roll(0.30))
	box(v(17,-26,24),7.3,2.5,2.3,MILK,roll(0.30))
	bead(v(10,-9,24),6.5,ROSE)

func _small(key:String,at_point:Vector3,size:float,axes:=Basis.IDENTITY) -> void:
	begin(at_point,axes,size)
	sculpt(key)
	end()

func _satchel() -> void:
	if model.pocket.is_empty():return
	# 子视口的左下方同时装入可取用的小实物，独立抵消街区旋转。拖动时实物跟随手指。
	clip("pocket")
	begin(Orbit.from_screen(POUCH,597),Orbit.CAMERA)
	var keys:Array=model.pocket
	var step:=87.0 if keys.size()==2 else 65.0
	var size:=0.74 if keys.size()<3 else 0.62
	for i in keys.size():
		var x:float=(i-(keys.size()-1)*0.5)*step
		var p:=v(x,0,0)
		coin(p+v(0,0,-28),34.5 if keys.size()<3 else 30,5,MERINGUE)
		if keys[i]=="bucket" and model.shell_count>0:
			_small("bucket",p-v(0,8,0),size,tilt(0.17))
			for j in int(model.shell_count):
				var pos:=p+v((j-(model.shell_count-1)*0.5)*17.6,20,14)
				_small(model.shells,pos,0.192)
		else:_small(keys[i],p,size,tilt(0.16))
	end()
	fixed()

func _animation_parts() -> void:
	# 飞行物只在相关动作生成，不为每一个没有发生过的动作创建隐形玩具。
	var op:String=built_event.action
	var n:int=built_event.origin
	var p:=Orbit.anchor(n)
	var goal:=Orbit.anchor(built_event.dest) if built_event.dest>=0 else p
	match op:
		"open","hop","sweep","clear":
			if built_event.argument is String or op=="clear":
				_fly("hide",built_event.old,p,p)
		"pair":_fly("slide",built_event.object,p,goal)
		"pour":
			for j in 5:
				_fly("pour",built_event.object,p,goal,j)
		"take","post","letter":
			var token:String="letter" if op=="post" else built_event.argument if op=="letter" else built_event.object
			_fly("store",token,p,Vector3.ZERO)
		"give":
			if built_event.argument=="shells":
				for i in int(model.shell_count):
					_fly("hand",model.shells,Vector3.ZERO,p,i,int(model.shell_count))
			else:
				var quantity:int=built_event.bag.size()
				for i in quantity:
					_fly("hand",built_event.bag[i],Vector3.ZERO,p,i,quantity)
		"ride":_fly("letter","letter",p,p)
		"tint":_fly("paint",built_event.object,p,p)
		"beat":
			if model.chapter=="beach":_fly("store",built_event.object,p,Vector3.ZERO)

func _fly(kind:String,token:String,p:Vector3,destination:Vector3,order:int=0,total:int=1) -> void:
	var index:=journey.size()
	journey.append({"way":kind,"name":token,"from":p,"to":destination,"idx":order,"qty":total})
	clip("flight",Vector3.ZERO,index)
	if kind=="pour":
		var tint:int={"milk":IVORY,"juice":GOLD,"water":SKY}[token]
		egg(Vector3.ZERO,6,11,6,tint)
	elif kind=="paint":bead(Vector3.ZERO,17,HUES[token])
	else:sculpt(token)
	fixed()


func _collection(g) -> void:
	# 三只独立玻璃橱窗，打开自己找到的藏品。未解锁格保留缎带礼盒，不提前透露答案。
	var origin:=Orbit.from_screen(Vector2(640,401),-167)
	begin(origin,Orbit.CAMERA)
	box(v(0,0,-20),454,175,22,0x985633)
	box(v(0,6,-2),451,173,11,0xffc472)
	box(v(0,4,6),436,157,11,MERINGUE)
	for j in 3:
		var dx:float=(j-1)*293.0
		var col:int=STREETS[(g.cabinet+j)%4]
		box(v(dx,7,20),137.5,148,8,mix_color(col,CREAM,0.56))
		coin(v(dx,19,25),123,9,mix_color(col,IVORY,0.73))
		hoop(v(dx,19,34),113,113,IVORY,Basis.IDENTITY)
		for s in [-1,1]:star(v(dx+s*91,113,35),11.8,GLAZE,Basis.IDENTITY)
	box(v(0,-105,42),462,15,19,TOAST)
	box(v(0,-96,47),462,10,19,IVORY)
	for side in [-1,1]:
		for j in 3:
			coin(v(451*side,-68+j*83,36),5.4,3.1,MERINGUE)
	end()
	for j in 3:
		var point:=Orbit.from_screen(Orbit.PODS[j],0)
		_pedestal(point-v(0,77),0.71,STREETS[(g.cabinet+j)%4])
		var unlocked:bool=g.journal.has(g.cabinet,j)
		clip("prize",point,j)
		stages.append(motion)
		begin(point,tilt(-0.11),1.68 if unlocked else 1.35)
		if unlocked:sculpt(Tales.prize(g.cabinet,j))
		else:accessory("gift")
		end()
		fixed()

func _recap_scene(cards) -> void:
	var items:Array=cards.items()
	for j in items.size():
		var spot:Vector2=cards.at(j)
		var center:=Orbit.from_screen(spot,22)
		var col:=accent if j==0 else second
		begin(Orbit.from_screen(spot,-171),Orbit.CAMERA)
		coin(Vector3.ZERO,137,13,col)
		coin(v(0,0,12),132,9,MILK)
		coin(v(0,0,20),119,7,mix_color(col,GLAZE,0.72))
		for i in 20:
			var b:=roll(TAU*i/20)
			bead(v(0,0,21)+b.y*125,3.5,GOLD if i%2 else col)
		end()
		_pedestal(center-v(0,96),0.98,col)
		clip("prize",center,j)
		stages.append(motion)
		begin(center,tilt(-0.14),2.00)
		sculpt(items[j])
		end()
		fixed()

func _treasure() -> void:
	var center:=Orbit.from_screen(PRIZE,20)
	begin(Orbit.from_screen(PRIZE,-190),Orbit.CAMERA)
	coin(Vector3.ZERO,154,14,mix_color(soil,GLAZE,0.62))
	coin(v(0,0,10),147,10,0xffe1a0)
	coin(v(0,0,18),141,7,GLAZE)
	coin(v(0,0,23),132,6,mix_color(second,CREAM,0.73))
	for j in 12:
		var axis:=roll(TAU*j/12.0)
		egg(axis.y*168+v(0,0,16),4.4,19,4.4,LEMON if j%2 else GLAZE,axis)
	end()
	_pedestal(center-v(0,109),1.20,accent)
	clip("prize",center,model.path)
	stages.append(motion)
	begin(center,tilt(-0.17),2.33)
	sculpt(model.trophy)
	end()
	fixed()
	for i in 8:
		var x:float=(212+51*(i%2))*(-1 if i<4 else 1)
		var point:=Orbit.from_screen(PRIZE+Vector2(x,(i%4-1.5)*63),35)
		clip("prize_star",point,i)
		star(point,12.2 if i%2 else 21,LEMON if i%2 else GOLD,Orbit.CAMERA*roll(-0.25+i*0.16),0.91)
		fixed()

func _pedestal(p:Vector3,s:float,tint:int) -> void:
	begin(p,Basis.IDENTITY,s)
	disk(v(0,-30),139,10,101,mix_color(CARAMEL,tint,0.28))
	disk(v(0,-23),142,6,99,GOLD)
	disk(v(0,-13),134,8,97,tint)
	disk(v(0,-5),138,6,99,IVORY)
	disk(v(0,0),124,3,83,MERINGUE)
	shade(v(0,3.5),89,65,0.35)
	for j in 15:
		var a:=TAU*j/15.0
		bead(v(134*sin(a),-14,97*cos(a)),5.3,MERINGUE)
	end()
