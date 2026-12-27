extends RefCounted
## 触点与控件只取这一份坐标。按下时的缩放、发光和小手示范都不改变命中范围。
const STAGE := Rect2(254,101,772,518)
const WHEEL := Rect2(317,565,646,54)
const GAUGE := Rect2(863,142,98,315)
const LAYERS := ["shape","glaze","paint","stamp"]
const SLOT_COUNT := 6
const HOLD := 3.0

static func card(i: int) -> Rect2:
	return Rect2(125+348*(i%3),184+221*(i/3),334,209)

static func page(g) -> Dictionary:
	var out := {}
	match g.page:
		"studio":_studio(g,out)
		"shelf":
			out["return"]=Rect2(49,109,206,61)
			out["filter"]=Rect2(1002,109,225,61)
			for i in g.items.size():out["piece/"+str(i)]=card(i)
			if g.sheet_count()>1:
				out["before"]=Rect2(413,627,125,66)
				out["after"]=Rect2(742,627,125,66)
		"sample","result","viewer":
			out["return"]=Rect2(32,112,214,72)
			out["inside"]=Rect2(1042,112,206,72)
			out["half"]=Rect2(363,622,184,73)
			out["spin"]=Rect2(561,622,193,73)
			if g.page=="sample":
				out["idea"]=Rect2(32,463,214,73)
				out["make"]=Rect2(769,622,237,73)
				out["parts"]=Rect2(1033,575,215,80)
				if g.sample_step>=0:out["previous_step"]=Rect2(32,563,214,77)
			elif g.page=="viewer":
				if not g.cleanup:out["edit"]=Rect2(769,622,237,73)
				out["remove"]=Rect2(1069,623,168,71)
			else:
				out["shelf"]=Rect2(32,622,211,73)
				out["new"]=Rect2(769,622,237,73)
				out["map"]=Rect2(1054,622,188,73)
		"kiln":pass
	return out

static func _studio(g, out: Dictionary) -> void:
	if g._warned:out["rescue"]=Rect2(258,112,161,70)
	out["sample"]=Rect2(22,111,212,117)
	for i in 4:out[LAYERS[i]]=Rect2(22,242+94*i,212,81)
	out["shelf"]=Rect2(22,622,212,73)
	out["undo"]=Rect2(256,622,76,73)
	out["redo"]=Rect2(344,622,76,73)
	out["half"]=Rect2(432,622,163,73)
	out["spin"]=Rect2(607,622,176,73)
	out["kiln"]=Rect2(796,622,228,73)
	match g.clay.layer:
		"shape":
			for i in 8:out["form/"+str(i)]=Rect2(1047+107*(i%2),154+94*(i/2),99,85)
			out["soften"]=Rect2(1047,537,206,70)
			out["new"]=Rect2(1047,622,206,73)
		"glaze":
			for i in 12:out["color/"+str(i)]=Rect2(1054+100*(i%2),154+62*(i/2),92,60)
			out["finish"]=Rect2(1047,537,206,70)
			out["blend"]=Rect2(1047,622,206,73)
		"paint","stamp":
			if g.clay.layer=="paint":
				for i in 4:out["brush/"+str(i)]=Rect2(1047+107*(i%2),154+106*(i/2),99,97)
			else:
				out["motifs"]=Rect2(1047,118,206,129)
				for i in 3:out["copies/"+str(i)]=Rect2(1046+71*i,265,66,89)
			for i in 3:out["size/"+str(i)]=Rect2(1046+71*i,417,66,83)
			out["colors"]=Rect2(1047,527,206,80)
			out["blend"]=Rect2(1047,622,206,73)

static func popup(g) -> Dictionary:
	if g.modal.is_empty():return {}
	var out := {"close":Rect2(1039,137,73,71)}
	match g.modal:
		"colors","blend":
			for i in 12:out["color/"+str(i)]=Rect2(211+145*(i%6),227+111*(i/6),132,100)
			if g.modal=="blend":
				out["cup/0"]=Rect2(258,442,113,98)
				out["cup/1"]=Rect2(440,442,113,98)
				out["mixed"]=Rect2(708,475,306,135)
				out["empty"]=Rect2(276,558,271,71)
			else:
				out["blend"]=Rect2(505,501,270,95)
		"motifs":
			for i in 10:
				var index: int = 10*g.motif_page+i
				out["motif/"+str(index)]=Rect2(205+176*(i%5),218+147*(i/5),166,134)
			out["before"]=Rect2(398,534,152,82)
			out["after"]=Rect2(730,534,152,82)
		"finish":
			for i in 3:out["finish/"+str(i)]=Rect2(225+286*i,257,259,274)
		"confirm_fire":
			out["fire"]=Rect2(466,237,348,297)
			out["cancel"]=Rect2(511,564,258,71)
		"switch","failed","delete","broken":
			out["cancel"]=Rect2(249,496,336,95)
			out[{"switch":"switch","failed":"retry","delete":"hold","broken":"hold"}[g.modal]]=Rect2(657,496,371,95)
			if g.modal=="failed":out["manage"]=Rect2(476,360,328,87)
	return out

static func hit(boxes: Dictionary, p: Vector2) -> String:
	for key in boxes:
		if boxes[key].has_point(p):return key
	return ""
