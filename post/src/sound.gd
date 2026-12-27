extends Node
## 语音队列只属于当前环节。进入下一环节时取消旧队列，读数和剧情片段则顺序播放。
var lines:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://src/lines.json"))
var music:=AudioStreamPlayer.new()
var scenic:=false
var music_cursor:=0.0
var music_active:=false # 记录音乐播放会话（含暂停挂起态），避免 stream_paused=true 时 playing=false 导致漏停
var speech:=AudioStreamPlayer.new()
var speech_active:=false # 记录语音播放会话（含暂停挂起态），防止暂停关语音后恢复复播
var effects:Array[AudioStreamPlayer]=[]
var cache:Dictionary={}
var voyage_cache:Dictionary={}
var slot:=0
var playlist:Array=[]
var current:=""
var last_finished:=""
var speaker:=""
var fallback:=0.0
var paused:=false
var prefs
var original:Array=[]
var muted_test:=false
var last_effect_frame:=-1
var last_effect:=""
var quiet_for:=.0

func _ready() -> void:
	lines.merge(JSON.parse_string(FileAccess.get_file_as_string("res://src/voice_map.json")))
	add_child(music)
	add_child(speech)
	speech.finished.connect(_finished)
	for i in 4:
		var channel:=AudioStreamPlayer.new()
		add_child(channel)
		effects.append(channel)
	music.stream=clip("garden")
	music.stream.loop=true
	music.volume_db=-52
	apply_settings()

func clip(key:String) -> AudioStream:
	if voyage_cache.has(key):return voyage_cache[key]
	if not cache.has(key):
		var entry:Array=lines.get(key,[])
		if entry.size()==5:
			# 每条是独立的 Ogg，直接读取对应的字节段，常驻内存与总字数无关。
			var source:=FileAccess.open("res://voice/"+str(entry[2])+".bin",FileAccess.READ)
			if source==null:return null
			source.seek(int(entry[3]))
			var data:=source.get_buffer(int(entry[4]))
			source.close()
			var stream:=AudioStreamOggVorbis.load_from_buffer(data)
			if stream==null:return null
			# 固定数量的邮局短句与远行分卷各自缓存，不能让邮局挤掉所有新字。
			if voyage_cache.size()>=48:voyage_cache.erase(voyage_cache.keys()[0])
			voyage_cache[key]=stream
			return stream
		else:cache[key]=load("res://audio/"+key+".ogg")
	return cache[key]

func scene(mode:String,phase:String) -> void:
	# 只在探索、剧情与奖励中播放。进课堂立即释放伴奏，避免麦克风收到自己的提示。
	var allow:=mode in ["home","map","movie","final"] or (mode=="lesson" and phase=="prize")
	if mode=="voyage":allow=phase in ["world","path","group","award","send","prize","story_finale"]
	if scenic==allow:return
	scenic=allow
	_music_state()

func _save_music_cursor() -> void:
	if music.stream==null:return
	if music.playing:
		music_cursor=fmod(music.get_playback_position(),maxf(.1,music.stream.get_length()))

func _stop_music(save_pos:=true) -> void:
	if save_pos:_save_music_cursor()
	music_active=false
	# 先 stop 销毁挂起流再清 stream_paused，避免解冻或切回前台时死灰复燃。
	music.stop()
	music.stream_paused=false

func _stop_speech(advance_queue:=false) -> void:
	var was_live:bool=speech_active or speech.playing or speech.stream_paused
	speech_active=false
	speech.stop()
	speech.stream_paused=false
	if advance_queue and was_live:
		fallback=.02 if muted_test else .1

func _stop_effects() -> void:
	for e in effects:
		e.stop()
		e.stream_paused=false

func _music_state() -> void:
	var allow:bool=scenic and prefs!=null and prefs.music and not muted_test
	if allow:
		if music.stream==null:return
		if paused:
			# 暂停或后台期间绝不新起播放；已有播放会话保持挂起，等待恢复时无缝续播。
			if music_active:music.stream_paused=true
			return
		if music_active:
			music.stream_paused=false
			if music.playing:return
		music.volume_db=-52
		music.stream_paused=false
		music.play(music_cursor)
		music_active=true
	elif music_active or music.playing or music.stream_paused:
		# 返回地图、进入互动学习或关闭音乐时记住进度并彻底停止，无论当前是否处于暂停/后台态。
		_stop_music(true)

func prepare_mic() -> void:
	silence()
	_stop_effects()
	_stop_music(true)

func apply_settings() -> void:
	_music_state()
	if prefs==null or not prefs.voice or muted_test:
		_stop_speech(current!="")
	if prefs==null or not prefs.sound or muted_test:
		_stop_effects()

func freeze(value:bool) -> void:
	# 进入暂停或切入后台前先记下准确进度，防止 stream_paused=true 后无法再读取实时播放位置。
	if value and not paused:_save_music_cursor()
	paused=value
	if value:
		if music_active or music.playing:music.stream_paused=true
		if speech_active or speech.playing:speech.stream_paused=true
		for e in effects:
			if e.playing:e.stream_paused=true
		return
	_music_state()
	if prefs!=null and prefs.voice and not muted_test and speech_active:
		speech.stream_paused=false
	else:
		_stop_speech(current!="")
	if prefs!=null and prefs.sound and not muted_test:
		for e in effects:e.stream_paused=false
	else:
		_stop_effects()

func fx(key:="tap") -> void:
	if prefs==null or not prefs.sound or muted_test or paused:return
	# 快速划过三块板只响一次触碰声，随后逐个播报数量，避免同一波形叠加爆音。
	var this_frame:=Engine.get_process_frames()
	if this_frame==last_effect_frame and key==last_effect:return
	last_effect_frame=this_frame
	last_effect=key
	var s:=effects[slot]
	slot=(slot+1)%effects.size()
	s.stream=clip(key)
	if s.stream==null:return
	s.volume_db=-7 if key=="tap" else -4
	quiet_for=0
	s.stream_paused=false
	s.play()

func silence() -> void:
	_stop_speech(false)
	current=""
	last_finished=""
	speaker=""
	playlist.clear()
	original.clear()
	fallback=0

func say(keys:Array) -> void:
	silence()
	original=keys.duplicate()
	playlist=keys.duplicate()
	_next()

func enqueue(key:String) -> void:
	if not current.begins_with("num") and current!="":
		silence()
	playlist.append(key)
	if current=="":_next()

func _next() -> void:
	if playlist.is_empty():
		current=""
		speaker=""
		return
	current=playlist.pop_front()
	if not lines.has(current):
		push_error("找不到台词 "+current)
		fallback=.1
		return
	speaker=lines[current][0]
	if prefs!=null and prefs.voice and not muted_test:
		quiet_for=0
		speech.stream=clip(current)
		if speech.stream==null:
			fallback=.12
			push_error("无法解码离线配音 "+current)
			return
		speech.stream_paused=false
		speech.play()
		speech_active=true
		if paused:speech.stream_paused=true
		# 音频设备失联时不中断游戏，其结果不记作听音作答。
		fallback=speech.stream.get_length()+1.2
	else:
		fallback=.02 if muted_test else .65

func _finished() -> void:
	speech_active=false
	speech.stream_paused=false
	last_finished=current
	fallback=0
	_next()

func _process(dt:float) -> void:
	if paused:return
	quiet_for=0.0 if speech.playing else minf(1,quiet_for+minf(dt,.08))
	for e in effects:
		if e.playing:quiet_for=0
	if fallback>0:
		fallback-=dt
		if fallback<=0:
			_stop_speech(false)
			_next()
	if music.playing:
		var duck:=-27.0 if speech.playing else -17.0
		music.volume_db=move_toward(music.volume_db,duck,dt*(46.0 if music.volume_db>duck else 30.0))

func replay() -> void:
	if not original.is_empty():say(original.duplicate())

func stop_all() -> void:
	silence()
	_stop_music(false)
	_stop_effects()
	speech.stream=null
	music.stream=null
	for e in effects:e.stream=null
	cache.clear()
	voyage_cache.clear()

func _exit_tree() -> void:
	stop_all()
