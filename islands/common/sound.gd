extends Node
## 每一页拥有独立的语音队列。切换任务立即取消旧语音，学习时不播放乐曲。
var speech:=AudioStreamPlayer.new()
var music:=AudioStreamPlayer.new()
var effects:Array[AudioStreamPlayer]=[]
var voices:Dictionary={}
var expression:Dictionary={}
var speaker:=""
var mouth:=""
var latency:=0.0
var cursor:=0.0
const ENERGY:="0123456789abcdef"
var bank:FileAccess
var pref:Dictionary
# 语音按字节偏移缓存，按钮和物件声音各自独立，换课时不会误删常用反馈。
var cache:Dictionary={}
var buttons:Dictionary={}
var props:Dictionary={}
var recent:Dictionary={}
const OBJECTS:={
	"brush":180,"chalk":180,"erase":190,"stamp":110,"page":130,"paper":120,
	"mix":180,"peel":155,"block":85,"roll":400,"basket":100,"scale":145,
	"coin":86,"bubble":65,"splash":220,"door":300,"cloth":200,"pour":380,
	"toy":280,"tidy":170,"wing":400,"snip":120
}
var playlist:=[]
var music_at:=0.0
var scene_music:=false
var suspended:=false
var next_gap:=0.0
var current_voice:=""
var wheel:=0
const FX:={
	"tap":["tap",1.0],"pop":["pop",1.0],"book":["soft",.87],"snap":["snap",1.0],"soft":["soft",1.0],
	"yes":["pop",1.24],"win":["snap",1.25],"paint":["soft",1.17]
}

func setup(subject:String,settings:Dictionary) -> void:
	pref=settings
	add_child(speech)
	add_child(music)
	music.volume_db=-15
	speech.volume_db=-1.8
	speech.finished.connect(_ended)
	for i in 4:
		var sound:=AudioStreamPlayer.new()
		add_child(sound)
		effects.append(sound)
	var path:="res://"+subject+"/"
	if ResourceLoader.exists(path+"music.ogg"):
		music.stream=load(path+"music.ogg")
		music.stream.loop=true
	latency=maxf(0,AudioServer.get_output_latency())
	if FileAccess.file_exists(path+"voice/expression.json"):
		expression=JSON.parse_string(FileAccess.get_file_as_string(path+"voice/expression.json"))
	if FileAccess.file_exists(path+"voice/index.json"):
		voices=JSON.parse_string(FileAccess.get_file_as_string(path+"voice/index.json"))
		bank=FileAccess.open(path+"voice/lines.bin",FileAccess.READ)
	for id in ["tap","pop","soft","snap"]:
		buttons[id]=load("res://common/audio/"+id+".ogg")

func _voice(text:String) -> AudioStreamOggVorbis:
	if not voices.has(text) or bank==null:return null
	var row:Array=voices[text]
	if cache.has(row[0]):return cache[row[0]]
	bank.seek(int(row[0]))
	var stream:=AudioStreamOggVorbis.load_from_buffer(bank.get_buffer(int(row[1])))
	if stream!=null:
		if cache.size()>=24:cache.erase(cache.keys()[0])
		cache[row[0]]=stream
	return stream

func fx(key:String) -> void:
	if not pref.effects or suspended:return
	var now:=Time.get_ticks_msec()
	if now-int(recent.get(key,-1000))<int(OBJECTS.get(key,45)):return
	recent[key]=now
	var object_sound:=OBJECTS.has(key)
	if object_sound and not props.has(key):
		var path:="res://common/audio/objects/"+key+".ogg"
		props[key]=load(path) if ResourceLoader.exists(path) else buttons.soft
	var setting:Array=FX.get(key,FX.tap)
	var player:=effects[wheel]
	wheel=(wheel+1)%effects.size()
	player.stop()
	player.stream=props[key] if object_sound else buttons[setting[0]]
	player.pitch_scale=1.0 if object_sound else setting[1]
	player.volume_db=(-9.5 if speaking() else -5.5) if object_sound else (-8.5 if speaking() else -5.0)
	player.play()

func _ended() -> void:
	if not playlist.is_empty():next_gap=.11

func clear() -> void:
	current_voice=""
	speaker=""
	mouth=""
	cursor=0
	playlist.clear()
	speech.stop()
	speech.stream_paused=false
	next_gap=0.0

func play(lines:Array) -> void:
	clear()
	if not pref.voice:return
	playlist=lines.duplicate()
	_advance()

func _advance() -> void:
	if suspended:return
	while not playlist.is_empty():
		var text:=str(playlist.pop_front())
		if text.is_empty():continue
		var sound:=_voice(text)
		if sound==null:
			push_warning("缺少离线语音 "+text)
			continue
		current_voice=text
		var envelope:Array=expression.get(text,["",""])
		speaker=envelope[0]
		mouth=envelope[1]
		cursor=0
		speech.stream=sound
		speech.play()
		return

func set_scene(active:bool) -> void:
	scene_music=active
	_sync()

func _sync() -> void:
	if not pref.voice:clear()
	if not pref.effects or suspended:
		for channel in effects:channel.stop()
	if not scene_music or not pref.music:
		if music.playing or music.stream_paused:
			music_at=music.get_playback_position()
			music.stop()
			music.stream_paused=false
	elif music.stream!=null and not suspended and not music.playing:
		music.play(fmod(music_at,maxf(.01,music.stream.get_length())))

func freeze(value:bool) -> void:
	if suspended==value:return
	suspended=value
	if not value:latency=maxf(0,AudioServer.get_output_latency())
	for player in [speech,music]:
		if player.playing or player.stream_paused:player.stream_paused=value
	_sync()

func articulating() -> bool:
	return not suspended and not speech.stream_paused and speech.playing

# 每一格表示成品配音的 40 毫秒音量。使用已经播放的位置，不从话筒或系统混音录制。
static func level_at(curve:String,seconds:float) -> float:
	if curve.is_empty():return -1
	if seconds<0:return 0
	var slot:=maxf(0.0,seconds*25.0-.5)
	var i:=floori(slot)
	if i>=curve.length():return 0
	var current:=maxi(0,ENERGY.find(curve[i]))/15.0
	var next:=maxi(0,ENERGY.find(curve[i+1]))/15.0 if i+1<curve.length() else 0.0
	return lerpf(current,next,slot-i)

func speech_energy() -> float:
	if not articulating():return 0
	if mouth.is_empty():return -1
	# 音频设备分批混音，偶发的游标回跳不应该让同一句口型来回闪动。
	cursor=maxf(cursor,speech.get_playback_position()+AudioServer.get_time_since_last_mix()-latency)
	return level_at(mouth,cursor)

func speaking() -> bool:
	return speech.playing or speech.stream_paused or not playlist.is_empty()

func tick(dt:float) -> void:
	if suspended:return
	if music.playing:
		music.volume_db=move_toward(music.volume_db,-20.5 if speaking() else -12.0,dt*(52.0 if speaking() else 11.0))
	if not playlist.is_empty() and not speech.playing:
		next_gap-=dt
		if next_gap<=0.0:_advance()

func close() -> void:
	# 主动退出时先断开播放队列，防止循环声景在销毁音频服务器时仍占用分卷。
	suspended=true
	clear()
	for player in [speech,music]+effects:
		player.stop()
		player.stream=null
	cache.clear()
	buttons.clear()
	props.clear()
	if bank!=null:
		bank.close()
		bank=null

func _exit_tree() -> void:
	close()
