extends RefCounted
## 由手摇轮角度统一驱动齿轮、水斗、管内水珠与花朵。手动试转只预览，取消可回原位。
const Train=preload("res://math/invention/train.gd")
const Work=preload("res://math/invention/work.gd")
const DRIVE:=2.83
const TUBE:=.29
const FALL:=.39
const GROW:=.48
var elapsed:=-1.0
var finish:=0.0
var start_turns:=0
var way:=1
var preview:=false
var landed:=0
var fresh:=false

static func phase(fraction:float) -> float:
	return acos(1.0-2*clampf(fraction,0,1))*DRIVE/PI

static func fraction(t:float) -> float:
	return .5-.5*cos(PI*clampf(t/DRIVE,0,1))

static func release(j:int,total:int) -> float:
	return phase((j+.5)/total)

func active() -> bool:
	return elapsed>=0

func stop() -> void:
	elapsed=-1
	preview=false
	fresh=false

func show(run:Work,signed_part:float) -> void:
	preview=true
	start_turns=run.turns
	way=1 if signed_part>=0 else -1
	elapsed=phase(absf(signed_part))

func begin(run:Work,from_turns:int,part:float,animate:bool) -> void:
	stop()
	if not animate:return
	start_turns=from_turns
	way=run.hand
	finish=DRIVE
	for k in run.card.gates.size():
		if run.water&(1<<k):
			var total:int=run.card.drops[k]
			finish=maxf(finish,release(total-1,total)+TUBE+FALL+GROW)
	elapsed=phase(part)
	landed=0
	fresh=true

func tick(dt:float,animate:bool) -> void:
	if not active() or preview:return
	elapsed+=dt
	if not animate or elapsed>=finish:stop()

func sample(run:Work) -> Dictionary:
	var live:=active()
	var current:=way if live else run.hand
	var rotations:float=start_turns+current*fraction(elapsed) if live else run.turns
	var train:=run.train
	var angles:=[]
	for i in train.sizes.size():angles.append(Train.angle(train,i,rotations))
	var result:={"moving":live,"hand":current,"rotations":rotations,"angles":angles,
		"mask":train.wet[current+1] if live else run.water,"beds":[],"hits":0}
	for k in run.card.gates.size():
		var total:int=run.card.drops[k]
		var on:bool=(result.mask&(1<<k))!=0
		var pose:={"pipe":[],"fall":[],"filled":0,"open":0.0,"splash":-1.0}
		if on and live:
			for j in total:
				var age:=elapsed-release(j,total)
				if age<0:continue
				if age<TUBE:pose.pipe.append(age/TUBE)
				elif age<TUBE+FALL:pose.fall.append((age-TUBE)/FALL)
				else:
					pose.filled+=1
					var t:=clampf((age-TUBE-FALL)/GROW,0,1)
					pose.splash=t
					pose.open+=(t*t*(3.0-2.0*t))/total
		elif on:
			pose.open=1.0
			pose.filled=total
		result.beds.append(pose)
		result.hits+=pose.filled
	return result
