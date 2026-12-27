extends RefCounted
## 一幕只记录孩子能改变的整数。演出图层、触区、允许的动作和下一步提示
## 从这组整数同时生成，触区不跟随摇摆，动画中也能继续操作。
const TAP:=1
const PICK:=2
const DROP:=4
const GOLD:=Color("#ffbc48")
const PINK:=Color("#f06770")
const MINT:=Color("#36b99b")
const BLUE:=Color("#429cde")
const PLUM:=Color("#875baa")
const DARK:=Color("#523c47")
const PAPER:=Color("#fffae9")
const WOOD:=Color("#d78b51")
const DARK_WOOD:=Color("#8c533e")
const ICE:=Color("#a8e0f0")
const MOSS:=Color("#76ba67")
const FOG:=Color("#83696836")
const PALE:=Color("#fff0c2")
const FRIENDS:=["rabbit","bear","hedgehog"]
var w:int
var q:int
var v:Array
var complete:=false
var marks:=[]
var pads:={}
var options:={}
var demo:=-1
var circular:={}
var hand:={}
var cutting:={}
var last_action:=-1

func start(world:int,page:int) -> void:
	w=world
	q=page
	last_action=-1
	v=initial()
	compose()

func initial() -> Array:
	return []

func layout() -> void:
	pass

func compose() -> void:
	complete=false
	demo=-1
	circular.clear()
	hand.clear()
	cutting.clear()
	marks.clear()
	pads.clear()
	options.clear()
	layout()
	if complete:
		options.clear()
		demo=-1
	elif demo<0 and not options.is_empty():
		demo=options.keys()[0]

## 256 进位。末字节 0 表示单击，其余值表示目标触点编号加一。
static func code(a:int,b:int=-1) -> int:
	return (a<<8)+(b+1)

func offer(a:int,b:int,next:Array,fx:String="snap",recommend:bool=false) -> void:
	if v==next:return
	var key:=code(a,b)
	options[key]={"v":next,"fx":fx}
	if recommend:demo=key

func step(key:int) -> void:
	last_action=key
	v=options[key].v
	compose()

func edit(i:int,n:int) -> Array:
	var next:=v.duplicate()
	next[i]=n
	return next

func add(n:int) -> Array:
	var next:=v.duplicate()
	next.append(n)
	return next

func move_one(a:int,b:int) -> Array:
	var next:=v.duplicate()
	next[a]-=1
	next[b]+=1
	return next

func total(items:Array) -> int:
	var amount:=0
	for item in items:amount+=item
	return amount

func pad(id:int,p:Vector2,role:int=TAP,width:float=88,height:float=0,piece:int=-1) -> void:
	var size:=Vector2(width,height if height>0 else width)
	pads[id]={"p":p,"size":size,"role":role,"piece":piece}

## 同一个带 tag 的物体在两次操作之间保有身份，例如树上摘下来的那一颗苹果。
func put(kind:String,p:Vector2,d:float=100,hue:int=0,n:int=0,meta:Dictionary={}) -> int:
	marks.append({"kind":kind,"p":p,"d":d,"hue":hue,"n":n,"meta":meta})
	return marks.size()-1

func tagged(kind:String,p:Vector2,d:float,id:String,hue:int=0,n:int=0,meta:Dictionary={}) -> int:
	var data:=meta.duplicate()
	data.tag=id
	return put(kind,p,d,hue,n,data)

## 货物、餐点按位置计数。搬走中间一件时，只把末尾那件补到原位。
func counted(kind:String,p:Vector2,d:float,place:int,slot:int,hue:int=0) -> int:
	return tagged(kind,p,d,"pool_%s_%d_%d"%[kind,place,slot],hue,0,{"pool":true})

func tile(p:Vector2,size:Vector2,c:Color,radius:float=16,depth:float=5,rim:Color=PAPER,border:float=2) -> void:
	put("_plate",p,100,0,0,{"size":size,"c":c,"r":radius,"depth":depth,"rim":rim,"b":border})

func oval(p:Vector2,rx:float,ry:float,c:Color,angle:float=0) -> void:
	put("_oval",p,rx,0,0,{"y":ry,"c":c,"angle":angle})

func disk(p:Vector2,r:float,c:Color) -> void:
	put("_disk",p,r,0,0,{"c":c})

func line(p:Vector2,end:Vector2,c:Color,width:float=4) -> void:
	if p.distance_squared_to(end)<.01:return
	put("_line",p,width,0,0,{"to":end,"c":c})

func thread(p:Vector2,end:Vector2,c:Color=WOOD,width:float=3,space:float=13) -> void:
	var length:=p.distance_to(end)
	var direction:=p.direction_to(end)
	for i in ceili(length/space):
		var origin:=p+direction*space*i
		line(origin,origin+direction*minf(space*.49,length-i*space),c,width)

func arc(p:Vector2,r:float,a:float,b:float,c:Color,width:float=4) -> void:
	put("_arc",p,r,0,0,{"a":a,"b":b,"c":c,"w":width})

func text(s:String,p:Vector2,size:int=28,c:Color=DARK,limit:float=0) -> void:
	put("_text",p,size,0,0,{"s":s,"c":c,"limit":limit})

func dots(p:Vector2,n:int,diameter:float=14,c:Color=DARK,span:int=5,capacity:int=0) -> void:
	put("_dots",p,diameter,0,n,{"c":c,"span":span,"cap":capacity})

func shadow(p:Vector2,width:float,depth:float=10) -> void:
	put("_shadow",p,width,0,0,{"depth":depth})

func ground(p:Vector2,width:float=350,tint:Color=Color("#b9d982")) -> void:
	oval(p+Vector2(0,6),width*.5,22,tint.darkened(.13))
	oval(p,width*.5,21,tint)
	oval(p-Vector2(6,3),width*.42,16,tint.lightened(.22))

func shelf(p:Vector2,width:float=320,tint:Color=WOOD) -> void:
	tile(p,Vector2(width,22),tint,9,6,tint.lightened(.4),2)
	for a in [-1,1]:
		disk(p+Vector2(a*(width*.5-16),0),4,DARK_WOOD)

func puddle(p:Vector2,width:float=360,depth:float=45) -> void:
	oval(p+Vector2(0,6),width*.5,depth,Color("#68b5d5"))
	oval(p,width*.5,depth,Color("#96ddea"))
	for i in 4:
		var f:=Vector2((i-1.5)*width*.20,depth*(.32 if i%2 else -.35))
		line(p+f,p+f+Vector2(width*.07,0),Color("#c5f1ef"),4)

func plate(p:Vector2,width:float=120,depth:float=53,tint:Color=BLUE) -> void:
	shadow(p+Vector2(0,depth*.35),width,depth*.26)
	oval(p+Vector2(0,5),width*.5,depth*.5,tint.darkened(.25))
	oval(p,width*.5,depth*.5,tint)
	oval(p-Vector2(0,2),width*.46,depth*.44,PAPER)
	oval(p,width*.36,depth*.33,tint.lightened(.74))

func hole(p:Vector2,size:float=70,tint:Color=WOOD) -> void:
	disk(p+Vector2(0,3),size*.5,PAPER)
	disk(p,size*.5,tint.darkened(.24))
	disk(p+Vector2(0,1.5),size*.46,tint.lightened(.64))
	for i in 12:arc(p,size*.39,TAU*i/12.0,TAU*(i+.41)/12.0,tint.darkened(.12),2)

func friend(kind:String,p:Vector2,size:float=105,happy:bool=false,tag:String="") -> int:
	return tagged(kind,p,size,tag,0,0,{"used":happy,"sway":true})

func beam(p:Vector2,width:float,c:Color=WOOD) -> void:
	tile(p,Vector2(width,27),c,10,5,c.lightened(.4),2)
	line(p+Vector2(-width*.4,-5),p+Vector2(width*.4,-5),c.lightened(.32),3)

func button(id:int,p:Vector2,kind:String,size:float=78,hue:int=0,n:int=0) -> void:
	var item:=put(kind,p,size,hue,n)
	pad(id,p,TAP,maxf(size,76),0,item)

func source(id:int,p:Vector2,kind:String,size:float=82,hue:int=0,n:int=0,meta:Dictionary={}) -> void:
	var item:=put(kind,p,size,hue,n,meta)
	pad(id,p,PICK,maxf(size,80),0,item)

## 纹样按弧线上灯串、按竖排穿门帘，每个空位可以独立接收拖放。
func pattern(nodes:Array,symbols:Array,missing:Array,supply:Array,kind_list:Array,lamp:bool=false) -> void:
	complete=not v.has(-1)
	for j in nodes.size():
		var p:Vector2=nodes[j]
		var slot:=missing.find(j)
		var icon:int=symbols[j] if slot<0 else v[slot]
		if icon<0:
			hole(p,69,PLUM if lamp else MINT)
			pad(40+j,p,DROP,80)
			offer(symbols[j],40+j,edit(slot,symbols[j]),"door" if lamp else "wing")
		else:
			if lamp:
				disk(p,35,Color("#ffd56359"))
				disk(p,30,Color("#fff2af"))
			put(kind_list[icon],p,61 if lamp else 68,[0,4,3][icon],0,{"glow":lamp})
	for i in supply.size():
		var pos:Vector2=supply[i]
		plate(pos+Vector2(0,18),114,50,[PINK,PLUM,MINT][i])
		source(i,pos,kind_list[i],82,[0,4,3][i])

## 按顺序点、或者拖到指定去处。完整手势只有抬手一次才产生一个动作。
func ship_to(id:int,item:int,to:int,next:Array,fx:String="basket",tap_also:bool=true,span:float=90) -> void:
	pad(id,marks[item].p,PICK|(TAP if tap_also else 0),span,0,item)
	if tap_also:offer(id,-1,next,fx)
	offer(id,to,next,fx)

## 端到端铺桥。只存各木板的实际格数，撤掉中段也会把后段往前合拢。
func bridge(count:int,lengths:Array,origin:Vector2,unit:float,supply:Array) -> void:
	var used:=total(v)
	complete=used==count
	var whole:=count*unit
	for dy in [-20,19]:
		line(origin+Vector2(-8,dy),origin+Vector2(whole+8,dy),DARK_WOOD,9)
	for i in count:
		var cell:=origin+Vector2((i+.5)*unit,0)
		tile(cell,Vector2(unit-4,48),Color("#fff0c9"),8,1,Color("#ce9065"),2)
		disk(cell,5,WOOD)
	var cursor:=0
	for j in v.size():
		var n:int=v[j]
		var p:=origin+Vector2((cursor+n*.5)*unit,0)
		var obj:=put("board",p,unit,n-1,n)
		pad(40+j,p,TAP,unit*n,76,obj)
		var next:=v.duplicate()
		next.remove_at(j)
		offer(40+j,-1,next,"block")
		cursor+=n
	if not complete:pad(80,origin+Vector2((used+count)*unit*.5,0),DROP,(count-used)*unit,102)
	for i in lengths.size():
		var n:int=lengths[i]
		var p:Vector2=supply[i]
		var obj:=put("board",p,unit,n-1,n)
		pad(i,p,PICK|TAP,n*unit+12,94,obj)
		if n+used<=count:
			offer(i,-1,add(n),"block",true)
			offer(i,80,add(n),"block")

## 公平分配允许先把几块都给同一位，再自己取回。总数由桌上和各盘数量共同维持。
func feast(people:Array,positions:Array,food:String,amount:int,table:Vector2) -> void:
	var left:=amount-total(v)
	complete=left==0 and v.count(amount/people.size())==people.size()
	var span:=104 if food=="apple" else 92
	var small:=52 if food=="apple" else 58
	for i in people.size():
		var p:Vector2=positions[i]
		var greeting:bool=complete and people[i]=="person_star"
		friend(people[i],p-Vector2(25,54) if greeting else p-Vector2(0,68),96,v[i]>0,"guest"+str(i))
		plate(p,172,80,[MINT,BLUE,PINK,PLUM][i])
		for j in v[i]:
			var x:float=(j%4-(mini(v[i]-4*floori(j/4.0),4)-1)*.5)
			var d:int=small if v[i]<=3 else 39
			var dy:=(-19 if j<4 else 14) if v[i]>4 else -7
			if greeting and j==0:dy=-28
			counted(food,p+Vector2(x*d*.98,dy),d,i,j)
		pad(40+i,p-Vector2(0,34),DROP|TAP,174,154)
		if v[i]>0:
			offer(40+i,-1,edit(i,v[i]-1),"basket",v[i]>amount/people.size())
	tile(table,Vector2(span*amount+48,86),Color("#f7b994"),39,5,PAPER,4)
	for j in amount:
		var p:=table+Vector2((j-(amount-1)*.5)*span,0)
		oval(p,37,30,Color("#af6b4d33"))
		if j>=left:continue
		pad(j,p,PICK,82,89,counted(food,p,75,10,j))
		for i in people.size():
			if v[i]>=amount:continue
			offer(j,40+i,edit(i,v[i]+1),"basket",j==0 and v[i]<amount/people.size())


## 硬币和砝码都可取回。提示离当前组合最近的合法搭配，不要求用户采用固定的解。
static func nearest_mask(current:Array,coins:Array,target:int) -> Array:
	var nearest:=[]
	var cost:=999
	for bits in (1<<current.size()):
		var price:=0
		var edits:=0
		var mask:=[]
		for j in current.size():
			var use:=(bits>>j)&1
			mask.append(use)
			price+=use*coins[j]
			edits+=abs(current[j]-use)
		if price==target and edits<cost:
			nearest=mask
			cost=edits
	return nearest
