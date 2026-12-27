extends RefCounted
## 观察语只根据已算出的有效传动选择。图纸名称或预期搭法都不参与物理结论。
const Work=preload("res://math/invention/work.gd")
const Train=preload("res://math/invention/train.gd")
const Lines=preload("res://math/invention/lines.gd")

static func topic(run:Work) -> String:
	if run.pick<0:return "choose"
	if run.pick>0:return "place"
	if run.water==run.card.all:return "both" if run.card.gates.size()>1 else "done"
	var mark:=Train.status(run.card,run.train,run.hand)
	if mark=="ready":return "ready"
	if mark=="wrong":return "flip"
	if mark=="repair":return "repair"
	if run.water!=0:return "half"
	return run.card.task

static func observation(run:Work) -> String:
	var train:=run.train
	var card:=run.card
	var reason:=Train.status(card,train,run.hand)
	if reason!="ready":return Lines.TALK[reason]
	if card.gates.size()>1:return Lines.TALK.both
	var first:int=Train.TEETH[train.sizes[0]]
	var last:int=Train.TEETH[train.sizes[1]]
	if card.task=="fork":return Lines.TALK.two_paths
	if card.task=="speed":return Lines.DROPS[card.drops[0]]
	if first==last*2:return Lines.TALK.double
	if last==first*2:return Lines.TALK.slow
	if first!=last:return Lines.DROPS[card.drops[0]]
	if card.task=="start" and train.powered[1]==1:return Lines.TALK.same
	if card.task=="row":return Lines.DROPS[card.drops[0]]
	if card.task=="arrow":return Lines.TALK.done
	if card.free_build():return Lines.TALK.garden
	for i in range(1,train.sizes.size()):
		if train.powered[i]!=0 and train.sizes[i]>train.sizes[0]:return Lines.TALK.fast
	return Lines.TALK.opposite

static func immediate(line:String) -> bool:
	return line in [Lines.TALK.double,Lines.TALK.slow,Lines.TALK.same,Lines.TALK.fast,Lines.TALK.opposite,
		Lines.TALK.try,Lines.TALK.wrong,Lines.TALK.repair]
