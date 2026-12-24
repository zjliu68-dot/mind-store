extends Control

const STORE := "res://scenes/Main.tscn"
const TASKS := {
	9: ["书包里的回信", "书包夹层里露出一个纸角。把信纸展开，看看妈妈想说什么。", ["拉开书包", "拿出纸条", "展开回信"], ["一张折得方方正正的纸，夹在书里。", "纸上是妈妈的笔迹。", "宝贝，对不起，妈妈不该没问你就翻你的日记。周末我们聊聊，好吗？"]],
	13: ["阿朵的两张卡", "把两句话放进卡片。还有一句是暂时无法确定的猜测。", ["模型的一边断了。", "我很心疼。", "他就是故意的。"], ["事实能被照片拍下来。", "感受是你心里真实的声音。", "猜测可以先放在一边，等听完对方再判断。"]],
	18: ["安静陪伴", "吴子涵还没开口。试试陪她坐一会儿，留意周围的变化。", ["坐在旁边", "听一听展厅里的声音", "给她一点时间"], ["你们之间留了一个书包宽的位置。", "远处的脚步声慢慢小了。", "吴子涵抬起头，像是想说点什么。"]],
	23: ["私信草稿箱", "试着拼一条私信，按“理解对方、说出担心、提出请求”的顺序点选。练习不会发送消息。", ["我知道你觉得好玩。", "我担心他看到会难过。", "能先撤回照片吗？"], ["先让对方知道你听懂了他的想法。", "说出你在担心什么。", "请求越具体，朋友越清楚能做什么。"]]
}
var stage := preload("res://scripts/JourneyStage.gd").new()
const SchoolDay = preload("res://scripts/SchoolDay.gd")
var school: SchoolDay
var chapter: int
var story: Dictionary
var current: Dictionary
var index := 0
var beat := 0
var pick := -1
var answers: Array[Dictionary] = []
var page := Control.new()
var text_area := Control.new()
var leave := ConfirmationDialog.new()
var mode := ""
var bridge := ""
var prompt := ""
var pages: Array[Dictionary] = []
var setup_line := ""
var hint: Label
var actions: Array[Button] = []
var dots: Array[ColorRect] = []
var panel: Panel
const UI = preload("res://scripts/JourneyUI.gd")

func _ready() -> void:
	if not GameManager.is_training_mode():
		GameManager.change_scene_with_fade(STORE,true)
		return
	chapter = GameManager.training_index
	var book: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/training_journey.json"))
	story = book[chapter]
	add_child(page)
	page.size = size
	page.add_child(stage)
	stage.size = page.size
	var header := Panel.new()
	header.position = Vector2(22,18)
	header.size = Vector2(244,46)
	header.add_theme_stylebox_override("panel",UI.tile(Color("432e26f4"),Color("dfa65b"),2,2))
	page.add_child(header)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/props/" + stage.PROPS[chapter] + "_unlocked.png")
	icon.texture_filter = TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(10,7)
	icon.size = Vector2(32,32)
	header.add_child(icon)
	UI.label(header,story.title,Rect2(48,0,95,46),19,UI.CREAM)
	for i in story.items.size():
		var dot := ColorRect.new()
		dot.position = Vector2(149+i*18,16)
		dot.rotation = PI/4
		dot.size = Vector2(10,10)
		dots.append(dot)
		header.add_child(dot)
	_button(page,"返回小店",Rect2(812,19,126,42),leave.popup_centered,false)
	page.add_child(text_area)
	add_child(leave)
	leave.title = "回到便利店？"
	leave.dialog_text = "这次还没盖章，下次会从本章开头开始。"
	leave.ok_button_text = "返回"
	leave.cancel_button_text = "继续体验"
	leave.confirmed.connect(func(): GameManager.change_scene_with_fade(STORE,true))
	leave.visibility_changed.connect(_pause_exploration)
	if chapter == 0:
		school = SchoolDay.new()
		page.add_child(school)
		page.move_child(school,1)
		school.ask.connect(_school_question)
		school.reacted.connect(_school_reaction)
		_show_school()
		school.start(story)
	else:
		_begin()

func _pause_exploration() -> void:
	if school and is_instance_valid(school):
		school.process_mode = Node.PROCESS_MODE_DISABLED if leave.visible else Node.PROCESS_MODE_INHERIT
		if leave.visible:
			school._release()

func _show_school() -> void:
	mode = "school"
	actions.clear()
	stage.hide()
	text_area.hide()
	for i in dots.size():
		dots[i].modulate = UI.GOLD if i < answers.size() else Color("947765")

func _school_question() -> void:
	index = answers.size()
	current = story.items[index]
	prompt = current.prompt
	text_area.show()
	stage.show()
	_question()

func _school_reaction() -> void:
	stage.show()
	text_area.show()
	_feedback(pick)

func _unhandled_input(event: InputEvent) -> void:
	if not page.visible or leave.visible:
		return
	if mode == "school" and school.handle(event):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		leave.popup_centered()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_1,KEY_2,KEY_3] and mode == "question":
		actions[event.keycode-KEY_1].pressed.emit()
	elif event.is_action_pressed("interact") and actions.size() > 0 and not actions.back().disabled and mode not in ["question","task"]:
		actions.back().pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()

func _button(parent: Control, msg: String, rect: Rect2, action: Callable, primary := true) -> Button:
	var b := Button.new()
	UI.dress(b,primary)
	b.text = msg
	b.position = rect.position
	b.size = rect.size
	b.pressed.connect(action)
	parent.add_child(b)
	if parent == panel:
		actions.append(b)
	return b

func _open(state: String, speaker: String, height: int) -> void:
	mode = state
	actions.clear()
	for c in text_area.get_children():
		text_area.remove_child(c)
		c.queue_free()
	for i in dots.size():
		dots[i].modulate = UI.GOLD if i <= index else Color("947765")
	var top := 574 - height
	text_area.position = Vector2(38,top)
	text_area.size = Vector2(884,height)
	panel = UI.frame(text_area,Rect2(0,0,884,height))
	UI.badge(panel,speaker,Rect2(28,-23,maxi(122,44+speaker.length()*19),41))
	stage.set_horizon(top)
	panel.position.y = 6
	panel.create_tween().tween_property(panel,"position:y",0.0,0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _say(line: String) -> void:
	_open("intro",stage.moment,220)
	UI.label(panel,line,Rect2(34,29,816,113),19)
	_button(panel,"继续   ›",Rect2(685,152,164,44),_next_page)

func _begin() -> void:
	current = story.items[index]
	beat = 0
	pages.clear()
	for i in current.intro.size():
		var text: String = current.intro[i]
		while text.length() > 94:
			var cut := text.rfind("。",82)+1
			if cut < 25:
				cut = text.rfind("，",82)+1
			if cut < 1:
				cut = 80
			pages.append({"line":text.left(cut),"beat":i})
			text = text.substr(cut)
		pages.append({"line":text,"beat":i})
	prompt = current.prompt
	setup_line = ""
	# Present longer conversations before the question, in their original order.
	if prompt.length() > 76:
		var split := prompt.rfind("。")+1
		if prompt.substr(split,1) == "”":
			split += 1
		if split > 0 and split < prompt.length()-4:
			setup_line = prompt.left(split)
			prompt = prompt.substr(split)
	bridge = ""
	if not answers.is_empty():
		var last: Dictionary = answers.back()
		match int(last.item_id):
			6:
				if last.option == 1:
					bridge = "信纸还在书包里。傍晚你又摸到了纸角，决定试着写一次。"
			16:
				if last.option != 2:
					bridge = "过了一会儿，你回到展厅角落，决定亲自去问问她。"
			17:
				if last.option == 1:
					bridge = "走出几步，你又停了下来。身后传来吴子涵轻轻叫你的声音。"
			22:
				if last.option != 1:
					bridge = "当晚，聊天框还开着。你决定先打一条草稿，看看怎样才能把真实想法说清楚。"
	_next_page()

func _next_page() -> void:
	if not bridge.is_empty():
		stage.show_scene(chapter,int(current.id),-1,false)
		_say(bridge)
		bridge = ""
	elif beat < pages.size():
		stage.show_scene(chapter,int(current.id),pages[beat].beat,false)
		_say(pages[beat].line)
		beat += 1
	elif not setup_line.is_empty():
		stage.show_scene(chapter,int(current.id),-1,false)
		_say(setup_line)
		setup_line = ""
	elif TASKS.has(int(current.id)):
		stage.show_scene(chapter,int(current.id),-1,true)
		_task()
	else:
		_question()

func _task() -> void:
	var task: Array = TASKS[int(current.id)]
	var step: int = stage.step
	var multi := chapter in [2,4] and step < 3
	_open("task",task[0],290 if multi else 190)
	var note: String = task[1] if step == 0 else task[3][step-1]
	if int(current.id) == 13 and step < 3:
		note += "  找出%s。" % ["能确定的事实","心里的感受","还没核实的猜测"][step]
	hint = UI.label(panel,note,Rect2(34,27,818,60),19)
	if step == 3:
		_button(panel,"回到故事",Rect2(651,116,198,46),_question)
		return
	var y := panel.size.y-73
	if multi:
		var slots := [2,0,1] if chapter == 2 else [1,2,0]
		for n in 3:
			var slot: int = slots[n]
			var b := _button(panel,task[2][slot],Rect2(34+n*276,104,264,80),_try_task.bind(slot),false)
			b.disabled = slot < step
	else:
		var b := _button(panel,task[2][step],Rect2(564,y,285,46),_try_task.bind(step))
		if chapter == 3 and step > 0:
			var duration := 1.6
			var bar := ColorRect.new()
			bar.color = UI.GOLD
			bar.position = Vector2(5,39)
			bar.size = Vector2(0,4)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(bar)
			b.disabled = true
			var pause := bar.create_tween()
			pause.tween_property(bar,"size:x",275,duration)
			pause.tween_callback(b.set_disabled.bind(false))
	_button(panel,"跳过练习",Rect2(34,y,130,46),_question,false)
	UI.label(panel,"第 %d 步   /   3" % (step+1),Rect2(193,y,160,46),16)

func _try_task(slot: int) -> void:
	if slot != stage.step:
		hint.text = "再试试。" + ("这一张要找的是%s。" % ["事实","感受","猜测"][stage.step] if chapter == 2 else "先找出%s的那一句。" % ["理解对方","说出担心","提出请求"][stage.step])
		return
	stage.step += 1
	_task()

func _question() -> void:
	stage.show_scene(chapter,int(current.id),-1,false)
	var heights: Array[int] = []
	var total := 0
	for line in current.options:
		var height := 68 if str(line).length() > 40 else 47
		heights.append(height)
		total += height + 8
	var prompt_height := 64 if prompt.length() > 42 else 41
	_open("question","我的选择",total+prompt_height+57)
	UI.label(panel,prompt,Rect2(34,24,816,prompt_height),19)
	var y := 40 + prompt_height
	for i in 3:
		var b := _button(panel,"",Rect2(31,y,822,heights[i]),_respond.bind(i),false)
		var key := UI.label(b,["A","B","C"][i],Rect2(9,0,43,heights[i]),19,UI.TEAL)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var line := ColorRect.new()
		line.color = Color("e1bd8b")
		line.position = Vector2(52,10)
		line.size = Vector2(2,heights[i]-20)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(line)
		UI.label(b,current.options[i],Rect2(69,0,739,heights[i]),18)
		y += heights[i]+8

func _respond(i: int) -> void:
	pick = i
	if school and index == 3:
		_show_school()
		school.resume_after(4,i)
		return
	_feedback(i)

func _feedback(i: int) -> void:
	_open("feedback","阿朵",232)
	var face := TextureRect.new()
	face.texture = preload("res://assets/portraits/aduo_neutral.png") if chapter in [1,2,4] else preload("res://assets/portraits/aduo_happy.png")
	face.texture_filter = TEXTURE_FILTER_NEAREST
	face.position = Vector2(21,45)
	panel.add_child(face)
	UI.label(panel,current.feedback[i],Rect2(159,30,688,105),20)
	_button(panel,"换个做法",Rect2(478,157,159,48),_question,false)
	_button(panel,"写下手记" if index+1 == story.items.size() else "继续故事",Rect2(652,157,197,48),_commit)

func _commit() -> void:
	answers.append({"item_id":int(current.id),"dimension":current.dimension,"skill":current.skill,"option":pick+1,"text":current.options[pick]})
	if school and index+1 < story.items.size():
		_show_school()
		school.resume_after(index+1,pick)
		return
	if index+1 < story.items.size():
		index += 1
		_begin()
		return
	_complete()

func _complete() -> void:
	_open("complete","我的手记",214)
	UI.label(panel,"《%s》里，哪一刻让你最想再试一次？" % story.title,Rect2(34,27,812,55),22)
	UI.label(panel,"和阿朵聊完，就可以收下「%s」印章了。" % story.stamp,Rect2(34,80,812,42),18)
	_button(panel,"和阿朵聊聊",Rect2(627,140,221,48),_reflect)

func _reflect() -> void:
	page.hide()
	stage.reparent(self)
	stage.set_process(false)
	stage.modulate = Color("989383")
	stage.set_horizon(335)
	var form := SettlementManager.new()
	form.journey = true
	add_child(form)
	var summary: String = "在《%s》里，最后一次选择时，我选了：\n%s" % [story.title,answers.back().text]
	if school:
		summary = school.diary()
	var count := GameManager.training_stamps.size() + (0 if GameManager.training_stamps.has(story.title) else 1)
	var ending := "「%s」印章  ·  %d / 5\n" % [story.stamp,count]
	ending += "五枚都齐了，回店来找我吧！" if count == 5 else "下次再来挑一件小物吧。"
	form.start_settlement(story.title,{"perspective":summary,"reflection_prompt":story.reflection_prompt,"ending":ending},answers.front().text,"",answers)
