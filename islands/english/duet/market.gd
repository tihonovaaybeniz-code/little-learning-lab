extends RefCounted
## 柜台上只有提议、商量、制作和收下。两个人谁先开口都可以。
const Book=preload("res://english/duet/book.gd")
const Lines=preload("res://english/duet/lines.gd")
enum Scene { PICK, TALK, MAKE, DONE, ALBUM }
var book:=Book.new()
var world:=0
var row:Dictionary
var shelf:=[]
var seller:=[]
var products:=[]
var page:=-1
var shop:Array

func open(folder:String,island:int) -> void:
	book.open(folder)
	world=clampi(island,0,Lines.SHOPS.size()-1)
	shop=Lines.SHOPS[world]
	row=book.data.pages[world]
	for n in Lines.count(world):products.append(Lines.order(world,n))
	_restock()

func _restock() -> void:
	shelf=Lines.items(world,row.batch)
	# 不同意图用不同货架位置。店主不能只照抄客人的第几个格子。
	seller=shelf.duplicate()
	for n in 1+int(row.total)%2:seller.push_back(seller.pop_front())

func state() -> Scene:
	if page>=0:return Scene.ALBUM
	if row.wish<0 or row.offer<0:return Scene.PICK
	if not row.agreed:return Scene.TALK
	if not row.worked or row.trim<0:return Scene.MAKE
	return Scene.DONE

func ticket() -> Array:
	return row.orders[page] if page>=0 else Book.ticket(row)

func option(side:int,slot:int) -> int:
	return shelf[slot] if side==0 else seller[slot]

func material() -> int:
	return int(row.orders[page][2]) if page>=0 else row.offer

func detail() -> int:
	return int(row.orders[page][3]) if page>=0 else row.trim

func trim_id(k:int) -> String:
	return Lines.TRIM[shop[2]][k][0]

func wish_slot() -> int:
	return shelf.find(row.wish)

func offer_slot() -> int:
	return seller.find(row.offer)

func fresh() -> bool:
	return row.wish<0 and row.offer<0

func traded() -> bool:
	return row.worked and row.trim>=0

func suggest(side:int,slot:int) -> void:
	if state() not in [Scene.PICK,Scene.TALK]:return
	var choice:=option(side,slot)
	if side==0:
		row.wish=choice
		row.seller_first=row.offer>=0
	else:
		row.offer=choice
		row.seller_first=row.wish<0
	row.agreed=row.wish==row.offer
	book.mark()

func accept(value:bool) -> void:
	if state()!=Scene.TALK:return
	if value:row.agreed=true
	else:
		row.offer=-1
		row.seller_first=false
	book.mark()

func customize(which:int) -> void:
	if state()!=Scene.MAKE:return
	row.trim=which
	row.tool_first=row.worked
	_commit()

func operate() -> void:
	if state()!=Scene.MAKE or row.worked:return
	row.worked=true
	row.tool_first=row.trim<0
	_commit()

func _commit() -> void:
	book.mark()
	if not traded():return
	# 同款只挪到最前面，保存最后一次对话的实际提议及先后顺序。每岛至多十八种。
	for i in row.orders.size():
		if row.orders[i][2]==row.offer and row.orders[i][3]==row.trim:
			row.orders.remove_at(i)
			break
	row.orders.push_front(Book.ticket(row))
	row.total=mini(Book.CAP,row.total+1)

func start_over(turn_shelf:bool=false) -> void:
	page=-1
	if turn_shelf:row.batch=(row.batch+1)%Lines.batches(world)
	row.wish=-1
	row.offer=-1
	row.agreed=false
	row.trim=-1
	row.worked=false
	row.seller_first=false
	row.tool_first=false
	_restock()
	book.mark()

func copy_order() -> void:
	if page<0 or not (fresh() or traded()):return
	var item:=ticket()
	start_over()
	row.batch=item[0]
	row.wish=item[2]
	_restock()

func accepted(item:Array) -> Array:
	# 数量、方位和字母换成店主的提案时，再把新请求说清楚，避免把两个不同的词配在一起。
	if world in [10,12] or world>=15:return [Lines.CHAT.yes,products[item[2]].ask]
	return [Lines.CHAT.yes]

func captions() -> Array:
	var item:=ticket()
	var desire:int=item[1]
	var offer:int=item[2]
	var output:=[[],[]]
	if desire>=0:output[0]=products[desire].ask
	if offer>=0:output[1]=products[offer].offer
	if state()==Scene.MAKE:
		if item[1]!=item[2]:output[0]=accepted(item)[-1]
		if item[3]>=0:output[0]=Lines.trim(world,item[3])
		if row.worked:output[1]=Lines.action(world)
	if state() in [Scene.DONE,Scene.ALBUM]:
		output=[products[offer].result,Lines.action(world)]
	return output

func replay() -> Array:
	var item:=ticket()
	var buyer:Dictionary=products[item[1]]
	var vendor:Dictionary=products[item[2]]
	var first:=[buyer.ask,vendor.offer]
	if item[4]:first.reverse()
	if item[1]!=item[2]:first.append_array(accepted(item))
	var second:=[Lines.trim(world,item[3]),Lines.action(world)]
	if item[5]:second.reverse()
	var end:=[Lines.CHAT.pass,vendor.result]
	if vendor.result[0]!=Lines.CHAT.thanks[0]:end.append(Lines.CHAT.thanks)
	return first+second+end+[Lines.CHAT.reply]

func flag() -> String:
	var side:="R" if book.data.swap else "L"
	var key:="start"
	match state():
		Scene.PICK:
			if row.wish>=0:key="wish"
			elif row.offer>=0:key="offer"
		Scene.TALK:key="talk"
		Scene.MAKE:key="tool" if row.trim>=0 else ("trim" if row.worked else "make")
		Scene.DONE:key="done"
		Scene.ALBUM:key="album"
	return "shop_%02d_%s_%s_%d_%d_%d_%d_%d"%[world+1,side,key,row.batch,row.wish+1,row.offer+1,row.trim+1,row.orders.size()]
