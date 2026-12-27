extends RefCounted
## 所有触点统一用主控的设计坐标。按钮弹起、示范小手和缩放不改变命中区域。
const HOLD := 2.6
const LISTEN := 0.58
const PAINT := Rect2(220,106,798,492)
const DISPLAY := Rect2(328,175,624,405)
const RACK := Rect2(302,108,676,79)
const SIDE := Rect2(69,235,263,304)
const DISH := Rect2(1015,426,224,175)
const ACTIVE := ["route","feed","pair"]
const TOOLS := ["tool/0","tool/1","tool/2","tool/3","mirror","ground"]
const LEFT := ["change","teaching","spin","undo","sea"]
const PIECES := ["put","copy","edit","call"]

static func page(g) -> Dictionary:
	var out := {}
	match g.page:
		"studio":
			for i in LEFT.size():out[LEFT[i]]=Rect2(18,114+i*98,190,84)
			out.undo=Rect2(18,408,90,84)
			out.redo=Rect2(118,408,90,84)
			for i in TOOLS.size():out[TOOLS[i]]=Rect2(1030+(i%2)*120,114+(i/2)*98,111,84)
			for i in 3:out["width/"+str(i)]=Rect2(1029+i*79,408,76,84)
			out.send=Rect2(1030,505,231,87)
			for i in 12:out["color/"+str(i)]=Rect2(30+i*102,615,98,90)
			if g.book.meta.teaching:
				out.step_back=Rect2(227,506,76,78)
				out.step_next=Rect2(935,506,76,78)
		"spin":
			out.resume=Rect2(33,605,304,88)
			out.half=Rect2(484,605,312,88)
			out.send=Rect2(949,605,298,88)
		"sea":
			out.place=Rect2(25,112,266,83)
			out.album=Rect2(1032,112,223,83)
			out.reveal=DISH
			for i in 3:out[ACTIVE[i]]=Rect2(85+i*269,611,253,85)
			out.new=Rect2(892,607,302,89)
		"choice","album":
			out.close=Rect2(25,112,231,82)
			if g.items.size()>1:
				out.before=SIDE
				out.after=Rect2(948,235,263,304)
				if g.items.size()>10:out.seek=RACK
			if g.page=="choice":
				out.pick=Rect2(444,603,392,94)
			else:
				out.bottle=Rect2(1018,112,237,82)
				if g.items.is_empty():
					if not g.bottled:out.new=Rect2(451,604,378,93)
				elif g.bottled:out.recover=Rect2(454,604,372,93)
				else:
					for i in 4:out[PIECES[i]]=Rect2(29+309*i,607,294,88)
	return out

static func modal(g) -> Dictionary:
	if g.modal.is_empty():return {}
	var out := {"cancel":Rect2(274,495,321,94)}
	if g.modal=="store":out.hold=Rect2(643,495,358,94)
	else:out.retry=Rect2(643,495,358,94)
	return out

static func hit(keys: Dictionary, p: Vector2) -> String:
	for key in keys:
		if keys[key].has_point(p):return key
	return ""

static func active(g) -> Dictionary:
	return page(g) if g.modal.is_empty() else modal(g)
