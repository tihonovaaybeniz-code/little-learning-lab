extends RefCounted
## 每座岛按课程语义挑选六件不同的小玩具。缩小时每件至多使用两到三个网格。
const Props:=preload("res://english/props.gd")
const ITEMS:={
	"hello":["hello","gift","morning","thanks","welcome","bye"],
	"pets":["cat","fish","rabbit","frog","bird","dog"],
	"fruit":["apple","strawberry","banana","grapes","pear","orange"],
	"colors":["red","green","yellow","purple","pink","blue"],
	"toys":["ball","teddy","kite","doll","drum","car"],
	"cafe":["milk","cake","juice","bread","egg","basket"],
	"body":["eyes","hands","nose","ears","feet","mouth"],
	"clothes":["hat","scarf","shirt","socks","coat","shoes"],
	"weather":["sunny","cloudy","rainy","windy","snowy","rainbow"],
	"garden":["tree","butterfly","snail","leaf","bee","flower"],
	"beach":["1","4","2","5","shell","3"],
	"travel":["bus","plane","boat","rocket","train","truck"],
	"home":["in","next","on","up","under","down"],
	"feelings":["happy","cold","sad","hungry","hot","sleepy"],
	"move":["wave","run","jump","turn","clap","stop"],
	"abc":["apple","dog","grapes","E","B","hat"],
	"jkl":["juice","milk","pear","N","K","rabbit"],
	"stu":["sun","violin","yoyo","W","T","zebra"]
}
const PALETTES:={"red":"e74f49","yellow":"ffd32a","blue":"348ae5","green":"55b952","pink":"ff8dbe","purple":"9756d6"}

func symbol(lesson:Dictionary) -> String:
	var topic:String=lesson.get("topic","")
	if not ITEMS.has(topic):return "radio"
	var index:int=int(lesson.get("lesson_index",int(str(lesson.get("id","")).right(2))-1))
	return ITEMS[topic][clampi(index,0,5)]

func draw(canvas,lesson:Dictionary,center:Vector2,size:float) -> void:
	var k:=symbol(lesson)
	var span:=size*0.94
	var side:=span*0.5
	if Props.has_prop(k):
		Props.draw(canvas,k,center,span)
	elif PALETTES.has(k):
		var tone:=Color(PALETTES[k])
		for i in 5:
			var p:=center+Vector2.from_angle(i*TAU/5-PI*0.5)*side*0.52
			canvas.draw_circle(p+Vector2.DOWN*side*0.06,side*0.44,tone.darkened(0.25),true,-1,true)
			canvas.draw_circle(p,side*0.435,tone,true,-1,true)
		canvas.draw_circle(center,side*0.32,Color("fff5cd"),true,-1,true)
		canvas.draw_circle(center,side*0.19,tone.darkened(0.13),true,-1,true)
	elif k.is_valid_int():
		Props.draw(canvas,"shell",center+Vector2.LEFT*side*0.24,span*0.7)
		var p:=center+Vector2(side*0.43,side*0.15)
		canvas.draw_circle(p,side*0.48,Color("118998"),true,-1,true)
		canvas.label(k,p,int(span*0.36),Color.WHITE,side*0.75)
	elif k.length()==1:
		var letters:String=k+k.to_lower() if lesson.get("mode","")=="pair" else k
		canvas.label(letters,center,int(span*(0.49 if letters.length()>1 else 0.65)),Color("8356ba"),span*0.92)
		if letters.length()==1:canvas.star(center+Vector2(side*0.54,-side*0.47),side*0.23,Color("ff9e22"))
	elif k in ["in","on","under","next"]:
		var offset:Vector2={"in":Vector2(0,-0.1),"on":Vector2(0,-0.52),"under":Vector2(0,0.47),"next":Vector2(0.58,0.14)}[k]
		var box_at:=center+Vector2(-0.22 if k=="next" else 0.0,0.24 if k=="on" else -0.2 if k=="under" else 0.0)*side
		Props.draw(canvas,"box" if k=="in" else "crate",box_at,span*0.71)
		Props.draw(canvas,"ball",center+offset*side,span*0.39)
	else:
		canvas.pic("res://english/icons/"+k+".png",Rect2(center-Vector2.ONE*side,Vector2.ONE*span))
