extends ColorRect

signal accepted
var mail: Button

const UI = preload("res://assessment/scripts/StoryUI.gd")
const Score = preload("res://assessment/scripts/AssessmentScoring.gd")
const KEYS = ["understanding","regulation_assertiveness"]
const NAMES = ["情绪理解","情绪调节与自我表达"]

# DCSE-J (2020), p. 9, table 1. The radar is a descriptive game view.
const TOPICS = [
	["自尊","遇到困难时，我怎样看待自己？",["Ex1","T1","Ci1","F2","Co1"]],
	["自我主张","我能否尊重别人，也说出自己的需要？",["Ex2","T6","Ci5","F1","Co3"]],
	["理解他人情绪","我能从哪些线索看出对方的感受？",["Ex3","T2","Ci3","F5","Co5"]],
	["理解自身情绪","我当时有什么感受？",["Ex4","T4","Ci4","F4","Co4"]],
	["自我调节","我怎样应对自己的情绪？",["Ex5","T5","Ci6","F3","Co2"]],
	["调节他人情绪","别人难过时，我能怎样帮助对方？",["Ex6","T3","Ci2","F6","Co6"]]
]
const TIPS = [
	"遇到挫折时，想一想自己曾经克服过的困难。",
	"试着说出自己的需要，也给对方回应的机会。",
	"观察表情和语气，再问问对方的感受。",
	"给此刻的感受起个名字，想想它从哪里来。",
	"情绪涌上来时，先慢慢呼吸，再决定怎么做。",
	"先听对方说完，再问问想要陪伴还是建议。"
]
var entries := {}
var paper:Panel
var page:Control
var results:Dictionary
var times:Array = []

static func summary(stories,records):
	if stories.size()!=5 or not records is Dictionary:
		return {}
	var journal = {}
	var answers:Array[Dictionary] = []
	var bounds = [Vector2.ZERO,Vector2.ZERO]
	for story in stories:
		var saved = records.get(story.id,{})
		if not saved is Dictionary or saved.get("story_id",story.id)!=story.id:
			return {}
		var rows = saved.get("answers",[])
		if not rows is Array:
			return {}
		if rows.size()!=story.items.size():
			return {}
		for i in rows.size():
			var item = story.items[i]
			if not rows[i] is Dictionary or rows[i].get("item_id","")!=item.id:
				return {}
			var selected = rows[i].get("option_id",0)
			if typeof(selected) not in [TYPE_INT,TYPE_FLOAT] or selected!=int(selected):
				return {}
			var index = int(selected)-1
			if index<0 or index>=item.scores.size():
				return {}
			journal[item.id] = [UI.TITLES[stories.find(story)],item.prompt,item.options[index],float(item.scores[index]),float(item.scores.max()),float(item.scores.min())]
			answers.append({"item_id":item.id,"item_score":item.scores[index]})
			for j in 2:
				var weight = [Score.UNDERSTANDING,Score.REGULATION][j].get(item.id,0.0)
				bounds[j] += Vector2(item.scores.min(),item.scores.max())*weight
	var values = Score.calculate(answers)
	if values.is_empty():
		return {}
	var radar = []
	for topic in TOPICS:
		var total = 0.0
		var lo = 0.0
		var hi = 0.0
		for id in topic[2]:
			var row = journal[id]
			total += row[3]
			hi += row[4]
			lo += row[5]
		radar.append({"sum":total,"low":lo,"high":hi,"percent":100.0*(total-lo)/(hi-lo)})
	return {"values":values,"ranges":bounds,"journal":journal,"radar":radar}

static func time_label(ms:int):
	var seconds = int(ms/1000)
	return "%02d:%02d"%[int(seconds/60),seconds%60]

func setup(_data:Dictionary,records:Dictionary,stories:Array):
	results = summary(stories,records)
	if results.is_empty():
		hide()
		queue_free()
		return
	entries = results.journal
	for story in stories:
		var ms = int(records[story.id].get("duration_ms",-1))
		times.append(time_label(ms) if ms>=0 else "未记录")
	size = Vector2(960,600)
	color = Color("1d2036bc")
	z_index = 40
	paper = UI.panel(self,Rect2(74,30,812,540))
	UI.label(paper,Rect2(0,15,812,42),"小镇成长手账",26,UI.TEAL)
	UI.button(paper,Rect2(692,19,96,34),"合上",queue_free,true)
	mail = UI.button(paper,Rect2(22,17,154,38),"一封新来信",letter)
	mail.add_theme_constant_override("h_separation",8)
	var icon = Image.create(28,20,false,Image.FORMAT_RGBA8)
	icon.fill(UI.INK)
	icon.fill_rect(Rect2i(2,2,24,16),UI.PAPER)
	for x in 24:
		icon.fill_rect(Rect2i(x+2,3+int(mini(x,23-x)*.7),1,2),UI.RUST)
	icon.fill_rect(Rect2i(11,9,6,6),UI.RUST)
	mail.icon = ImageTexture.create_from_image(icon)
	overview()

func letter():
	turn()
	mail.hide()
	var card = UI.panel(page,Rect2(75,6,662,444),Color("fffaf0"))
	card.pivot_offset = Vector2(331,222)
	card.scale = Vector2.ONE*.93
	card.modulate.a = 0
	var tween = card.create_tween().set_parallel()
	tween.tween_property(card,"modulate:a",1.0,.22)
	tween.tween_property(card,"scale",Vector2.ONE,.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	UI.label(card,Rect2(0,21,662,28),"小 镇 邮 局    ·    寄 给 你",15,UI.RUST)
	UI.label(card,Rect2(0,55,662,40),"心愿便利店的邀请函",26,UI.TEAL)
	var lines = ["亲爱的小镇朋友：","今天，有个孩子来店里问，货架上有没有卖勇气。","他说，想和好朋友道歉，见了面却总开不了口。","我找遍了货架，也没找到。你愿意来和我一起想想办法吗？","从广场往左走，听见门铃响，就到啦！"]
	for i in 5:
		var line_label = UI.label(card,Rect2(53,109+i*40,560,34),lines[i],17)
		line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	UI.label(card,Rect2(378,313,244,32),"心愿便利店  ·  阿朵",18,UI.RUST)
	UI.button(card,Rect2(102,369,200,46),"放回手账",overview,true)
	UI.button(card,Rect2(326,369,236,46),"接受邀请",accepted.emit).grab_focus()


func turn():
	if page:
		paper.remove_child(page)
		page.queue_free()
	page = Control.new()
	UI.place(paper,page,Rect2(0,58,812,474))

func paragraph(parent,rect,words,font=16):
	var label = UI.label(parent,rect,"",font)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.text = words
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

func draw_radar():
	var center = Vector2(248,204)
	var shape = PackedVector2Array()
	for ring in range(5,0,-1):
		var hex = PackedVector2Array()
		for i in 6:
			var v = Vector2.UP.rotated(TAU*i/6.0)*136
			hex.append(center+v*ring/5.0)
			if ring==5:
				shape.append(center+v*results.radar[i].percent/100.0)
		page.draw_colored_polygon(hex,Color("fbf8e7") if ring%2 else Color("edecd5"))
		hex.append(hex[0])
		page.draw_polyline(hex,Color("c3b991"),1.5,true)
	for i in 6:
		page.draw_line(center,center+Vector2.UP.rotated(TAU*i/6.0)*136,Color("afab88"),1.5,true)
	for i in 6:
		var a = shape[i]
		var b = shape[(i+1)%6]
		if absf((a-center).cross(b-center))>0.001:
			page.draw_colored_polygon(PackedVector2Array([center,a,b]),Color("29988f70"))
		page.draw_line(a,b,UI.TEAL,3,true)
	for pt in shape:
		page.draw_circle(pt,6,UI.TEAL)
		page.draw_circle(pt,3.5,UI.HONEY)

func overview():
	mail.show()
	turn()
	page.draw.connect(draw_radar)
	var centers = [Vector2(248,29),Vector2(419,112),Vector2(419,296),Vector2(248,380),Vector2(77,296),Vector2(77,112)]
	var percentages = []
	for i in 6:
		var pct = snappedf(results.radar[i].percent,.1)
		percentages.append(pct)
		var button = UI.button(page,Rect2(centers[i]-Vector2(65,26),Vector2(130,52)),TOPICS[i][0]+"\n%.1f%%"%pct,detail.bind(i,0),true)
		button.add_theme_font_size_override("font_size",15)
		button.tooltip_text = TOPICS[i][1]
	var note = UI.panel(page,Rect2(502,18,286,380),Color("fffaf0"))
	UI.label(note,Rect2(0,13,286,34),"我的故事足迹",21,UI.TEAL)
	UI.label(note,Rect2(0,52,286,26),"五段故事  ·  每个维度 5 题",15)
	var confident = results.values.consistency_acceptable
	var spread = percentages.max()!=percentages.min()
	if confident and spread:
		for k in 2:
			var value = percentages.max() if k==0 else percentages.min()
			var tied = []
			for i in 6:
				if percentages[i]==value:
					tied.append(TOPICS[i][0])
			var y = 92+k*112
			UI.label(note,Rect2(12,y,262,27),"这次相对突出" if k==0 else "可以多练一练",16,UI.TEAL if k==0 else UI.RUST)
			var names = UI.label(note,Rect2(25,y+30,236,73),"",16)
			names.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			names.text = "、".join(tied)
	else:
		paragraph(note,Rect2(26,103,234,170),"相似情境中的选择差异较大。可以先回看当时的想法，这次暂不比较强弱。" if !confident else "六个方向这次得分相同。可以从感兴趣的故事开始回顾。",17)
	UI.label(note,Rect2(0,326,286,34),"点左侧维度，回看选择和练习",15,UI.TEAL)
	UI.label(page,Rect2(10,418,494,34),"中心 0%  ·  外圈 100%  ·  本次可得分范围内的位置",15)
	UI.button(page,Rect2(502,412,286,46),"量表得分与故事用时",scores)

func detail(i:int,n:int):
	turn()
	var topic = TOPICS[i]
	var count_items = topic[2].size()
	var entry = entries[topic[2][n]]
	UI.label(page,Rect2(0,5,812,35),topic[0]+"   ·   "+topic[1],20,UI.TEAL)
	var axis = results.radar[i]
	UI.label(page,Rect2(0,40,812,28),"五题合计 %.1f    ·    可得 %.1f 至 %.1f    ·    图上位置 %.1f%%"%[axis.sum,axis.low,axis.high,axis.percent],15)
	var note = UI.panel(page,Rect2(37,79,738,253),Color("fffbef"))
	UI.label(note,Rect2(20,12,698,30),"%s   ·   %s     %d / %d"%[entry[0],topic[2][n],n+1,count_items],17,UI.RUST)
	var prompt = entry[1]
	# A few questions depend on the preceding scene for their entire meaning.
	match topic[2][n]:
		"Ex5": prompt = "大家为了去海边还是去山里露营，争论得越来越激烈。你会怎么做？"
		"T6": prompt = "萌萌在漫画里给你画了一对大象耳朵，大家都在笑。你会对她说什么？"
		"Ci5": prompt = "家人说车里放不下朋友们送你的画，只能把画留下。你会如何回应？"
		"Co2": prompt = "弟弟说你不配得到生日礼物。面对他的话，你会如何反应？"
	paragraph(note,Rect2(32,49,674,104),prompt,17)
	UI.label(note,Rect2(488,147,228,30),"该题得分  %.1f / %.1f"%[entry[3],entry[4]],16,UI.TEAL)
	UI.label(note,Rect2(26,147,120,30),"当时的选择",17,UI.TEAL)
	paragraph(note,Rect2(32,174,674,75),entry[2],17)
	UI.label(page,Rect2(0,343,812,42),"试一试   ·   "+TIPS[i],16,UI.TEAL)
	UI.button(page,Rect2(40,402,185,44),"‹  上一个片段",detail.bind(i,posmod(n-1,count_items)),true)
	UI.button(page,Rect2(302,402,208,44),"回到手账",overview)
	UI.button(page,Rect2(587,402,185,44),"下一个片段  ›",detail.bind(i,(n+1)%count_items),true)

func scores():
	turn()
	UI.label(page,Rect2(0,4,812,30),"5 个故事   ·   33 次选择   ·   量表原始加权分",17)
	for i in 2:
		var y = 58+91*i
		var score = results.values[KEYS[i]]
		var limits:Vector2 = results.ranges[i]
		var f = clampf(inverse_lerp(limits.x,limits.y,score),0,1)
		var ink = [UI.TEAL,UI.RUST][i]
		UI.label(page,Rect2(62,y,290,28),NAMES[i],19,ink).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		UI.label(page,Rect2(488,y,260,28),"%.1f    （范围 %.1f – %.1f）"%[score,limits.x,limits.y],16,ink).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for fill in [false,true]:
			if fill and f<=0:
				continue
			var c = ink if fill else Color("ebd9b5")
			UI.panel(page,Rect2(64,y+40,684*(f if fill else 1.0),16),c).add_theme_stylebox_override("panel",UI.box(c,c,0))
	UI.label(page,Rect2(0,220,812,30),"横条表示本次得分在可能范围内的位置，不代表同龄排名。",15)
	UI.label(page,Rect2(0,262,812,32),"故事用时",17,UI.TEAL)
	for i in 5:
		var tile = UI.panel(page,Rect2(44+i*146,304,139,65),Color("fffaf0"))
		UI.label(tile,Rect2(0,4,139,25),UI.TITLES[i],15)
		UI.label(tile,Rect2(0,30,139,28),times[i],17,UI.TEAL)
	UI.button(page,Rect2(296,402,220,44),"回到手账",overview)
