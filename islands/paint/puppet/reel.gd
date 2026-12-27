extends RefCounted
## 使用用户排好的拍数求姿态，不依赖帧率。排练只演当前段，全剧支持暂停、继续和从头再演。
const Story = preload("res://paint/puppet/story.gd")
const EDIT := "edit"
const TRY := "preview"
const WATCH := "watch"
const PAUSED := "paused"
const END := "end"
var mode := EDIT
var clip := 0
var time := 0.0
var track := []
var speed := 1.0
var beat := -1
var cue := false

func start(story, one: bool = false, quick: bool = false) -> void:
	track = story.data.clips
	mode = TRY if one else WATCH
	clip = story.index if one else 0
	speed = 1.48 if quick else 1.0
	time = -0.09 if one else -0.36
	beat = -1
	cue = false

func stop() -> void:
	mode = EDIT
	track = []
	time = 0.0
	beat = -1
	cue = false

func playing() -> bool:
	return mode in [WATCH,TRY]

func full() -> bool:
	return mode in [WATCH,PAUSED,END]

func pause() -> void:
	if mode==WATCH:mode = PAUSED
	elif mode==PAUSED:mode = WATCH

func duration() -> float:
	return float(track[clip].time)*Story.BEAT if not track.is_empty() else 0.0

func ratio() -> float:
	return clampf(time/maxf(0.01,duration()),0.0,1.0)

func step(delta: float) -> String:
	cue = false
	if not playing():return ""
	time += maxf(0.0,delta)*speed
	var result := "frame"
	while time>=duration()+0.40:
		if mode==TRY:
			stop()
			return "edit"
		if clip==track.size()-1:
			time = duration()+0.4
			mode = END
			return "end"
		time -= duration()+0.40
		clip += 1
		beat = -1
		result = "scene"
	var next := mini(track[clip].time-1,floori(time/Story.BEAT))
	if next!=beat and next>=0:
		beat = next
		cue = track[clip].events[beat]!=0
		if result=="frame":result = "beat"
	return result
