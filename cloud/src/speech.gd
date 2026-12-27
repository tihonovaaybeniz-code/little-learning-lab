extends Node
## 完全离线。游戏只播放已打包的短句，绝不读取用户的声音。
var voice=AudioStreamPlayer.new()
var foley=AudioStreamPlayer.new()
var enabled:=true
var feedback:=true
var last_line:=""
var effects: Dictionary={}

func _ready() -> void:
	add_child(voice)
	add_child(foley)
	voice.volume_db=-1.5
	foley.volume_db=-19.
	for key in ["paper","spark","brush"]:
		effects[key]=_noise(key)

static func path_for(line:String) -> String:
	return "res://assets/voice/"+line.sha256_text().left(16)+".ogg"

func speak(line:String,remember:=true) -> void:
	if remember:last_line=line
	if not enabled or line=="":return
	var path:=path_for(line)
	if not ResourceLoader.exists(path):
		push_warning("未生成旁白 "+line)
		return
	voice.stop()
	voice.stream=load(path)
	voice.play()

func cancel() -> void:
	voice.stop()
	foley.stop()

func play_again() -> void:
	if last_line!="":speak(last_line)

func effect(tag:= "paper") -> void:
	if not feedback:return
	foley.stream=effects[tag]
	foley.play()

func _noise(kind:String) -> AudioStreamWAV:
	# 短促的翻页、布料和气泡拟音。仅用衰减的无定音高噪声。
	var out:=AudioStreamWAV.new()
	out.mix_rate=22050
	out.format=AudioStreamWAV.FORMAT_16_BITS
	var length:=1700 if kind=="spark" else 4300
	var data:=PackedByteArray()
	data.resize(length*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=kind.hash()
	var a:=0.
	for i in length:
		var t:=float(i)/length
		var decay:float=(1.-t)*(1.-t)*minf(1.,t*17.)
		a=lerpf(a,rng.randf_range(-1.,1.),.11+.37*t)
		var env:float=decay*(.3+.7*sin(5.*t)*sin(5.*t)) if kind=="brush" else decay
		data.encode_s16(i*2,clampi(int(a*env*29000.),-32766,32766))
	out.data=data
	return out
