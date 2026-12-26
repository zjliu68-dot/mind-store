extends Control

const Cast = preload("res://training/scripts/SchoolCast.gd")

const STORE := "res://shared/scenes/Main.tscn"
const Reactions = preload("res://training/scripts/JourneyReactions.gd")
const Practice = preload("res://training/scripts/JourneyPractice.gd")
var activity: Practice
var observations: Array[String] = []
var after_choice := false
var stage := preload("res://training/scripts/JourneyStage.gd").new()
const SchoolDay = preload("res://training/scripts/SchoolDay.gd")
var school: SchoolDay
var chapter: int
var story: Dictionary
var current: Dictionary
var index := 0
var beat := 0
var pick := -1
var answers: Array[Dictionary] = []
var page := Control.new()
var header := Panel.new()
var text_area := Control.new()
var leave := ConfirmationDialog.new()
var mode := ""
var bridge := ""
var prompt := ""
var pages: Array[Dictionary] = []
var setup_line := ""
var actions: Array[Button] = []
var dots: Array[ColorRect] = []
var panel: Panel
const UI = preload("res://training/scripts/JourneyUI.gd")

func _ready() -> void:
	if not GameManager.is_training_mode():
		GameManager.change_scene_with_fade(STORE,true)
		return
	chapter = GameManager.training_index
	var book: Array = JSON.parse_string(FileAccess.get_file_as_string("res://training/data/training_journey.json"))
	story = book[chapter]
	add_child(page)
	page.size = size
	page.add_child(stage)
	stage.size = page.size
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
	var book_ui := preload("res://training/scripts/PartnerBook.gd").new()
	book_ui.attach(self,Vector2(682,20),_can_read)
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

func _can_read() -> bool:
	return page.visible and not leave.visible

func _pause_exploration() -> void:
	if school and is_instance_valid(school):
		school.process_mode = Node.PROCESS_MODE_DISABLED if leave.visible else Node.PROCESS_MODE_INHERIT
		if leave.visible:
			school._release()

func _show_school() -> void:
	mode = "school"
	header.position.x = 22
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
	stage.visible = not school.visible
	if int(current.id) == 1:
		_play(1)
	else:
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
	elif mode == "draft" and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_1,KEY_2,KEY_3]:
		activity._edit(event.keycode-KEY_1)
	elif mode in ["draft","practice"] and event.is_action_pressed("interact") and not activity.proceed.disabled:
		activity.proceed.pressed.emit()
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
	if school and school.visible and school.world.room == 0:
		var focus_y := 360.0 if index == 0 else school.world.foot.y
		school.world.focus_view(maxf(20.0,focus_y-top+24.0))
		# The register is below the chapter badge when the camera pans up.
		header.position.x = 325 if index == 1 else 22
	panel.position.y = 6
	panel.create_tween().tween_property(panel,"position:y",0.0,0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _say(line: String) -> void:
	_open("intro",stage.moment,220)
	UI.label(panel,line,Rect2(34,29,816,113),19)
	_button(panel,"继续   ›",Rect2(685,152,164,44),_next_page)

func _begin() -> void:
	current = story.items[index]
	var partner_ids := {5:4,6:5,10:2,12:1,13:5,15:3,20:2,22:5}
	if partner_ids.has(int(current.id)):
		GameManager.meet_partner(partner_ids[int(current.id)])
	beat = 0
	pages.clear()
	# Investigating these scenes supplies the details previously told by the narrator.
	var intro: Array = current.intro
	match int(current.id):
		10: intro = [current.intro[0]+"我同班的陈宇正在帮忙擦桌子。"+"回来的时候，小模型掉在地上，一边摔断了。"]
		11: intro = ["值日老师路过，看看地上的碎片：“先把东西收好。等会儿我们一起听听是怎么回事。”"]
		12:
			var thought: String = ["我觉得他是故意的。","可能是我没放稳。","我也不确定他有没有看见。"][answers[0].option-1]
			intro = ["孙浩问起刚才的事，你小声说：“%s”下课后，你说要去便利店。旁边的陈宇也听见了。" % thought]
		15: intro = ["艺术节前一天，你在展厅帮忙摆画。你和吴子涵一起画过校园漫画。她的新作挂在最里面，她却一个人坐在角落。"]
		20:
			intro = []
			if "同伴矛盾" in GameManager.training_stamps:
				intro = ["手机亮了，是陈宇。我想起上次和他聊起小模型的那一天。"]
	for i in intro.size():
		var text: String = intro[i]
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
	match int(current.id):
		9: prompt = "读完妈妈的回信，你心里会怎么想？"
		14:
			if answers[0].option != 1:
				current = current.duplicate(true)
				current.options[2] = "“刚才模型摔坏了，我很心疼。现在我知道你也吓了一跳。谢谢你来解释，我想试着修好它。”"
				current.feedback[2] = "你说出了自己的心疼，也听到了陈宇的解释。你还可以请他一起想想修补的办法。"
		20: prompt = "如果照片里的同学看到群里的这些消息，你觉得他可能会有什么感受？"
		24:
			if answers.back().option == 3:
				prompt = "陈宇又回了一句：“我就说嘛，只是开个玩笑。”现在你会怎么想？"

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
				if last.option == 1:
					bridge = "你先给了她一点时间。整理完最后一幅画，你决定过去轻声问问她。"
				elif last.option == 3:
					bridge = "老师走过来，小声说：“我在旁边。有需要就叫我。”你走到吴子涵身边。"
			17:
				if last.option == 1:
					bridge = "走出几步，你又停了下来。身后传来吴子涵轻轻叫你的声音。"
				elif last.option == 3:
					bridge = "“能不能……等一等？”你停下来，等她慢慢开口。"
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
		if int(current.id) == 12:
			GameManager.meet_partner(5)
		stage.show_scene(chapter,int(current.id),-1,false)
		_say(setup_line)
		setup_line = ""
	elif int(current.id) in [5,9,10,13,15,20]:
		_play(int(current.id))
	else:
		_question()

func _play(number: int, draft := false, after := false) -> void:
	after_choice = after
	mode = "draft" if draft else "practice"
	actions.clear()
	text_area.hide()
	for i in dots.size():
		dots[i].modulate = UI.GOLD if i <= index else Color("947765")
	stage.show_scene(chapter,number,-1,not Practice.ACTIONS.has(number))
	stage.set_horizon(357)
	activity = Practice.new()
	page.add_child(activity)
	activity.finished.connect(_practice_done)
	activity.sent.connect(_send)
	activity.start(current,draft)
	if number == 1 and school:
		activity.follow_shop(school.world)

func _close_practice() -> void:
	page.remove_child(activity)
	activity.queue_free()
	activity = null
	text_area.show()

func _send(i: int) -> void:
	_close_practice()
	stage.show_scene(chapter,int(current.id),-1,false)
	_respond(i)

func _practice_done(note: String) -> void:
	_close_practice()
	if note.is_empty() and int(current.id) in [9,20]:
		prompt = current.prompt if int(current.id)==9 else "陈宇把同学趴在桌上睡觉的照片发到了群里。"+current.prompt
	elif note.is_empty() and int(current.id) == 10:
		prompt = "模型摔坏了，陈宇拿着抹布站在桌边，说自己擦桌子时碰到了它。"+current.prompt
	if not note.is_empty():
		if int(current.id) == 14:
			stage.repaired = true
		if school:
			school._remember(note)
		else:
			observations.append(note)
	if after_choice:
		stage.show_scene(chapter,int(current.id),-1,false)
		_advance()
	else:
		_question()

func _question() -> void:
	if int(current.id) == 12:
		GameManager.meet_partner(5)
	if Practice.DRAFTS.has(int(current.id)) or Practice.ACTIONS.has(int(current.id)):
		_play(int(current.id),true)
		return
	stage.show_scene(chapter,int(current.id),-1,false)
	var heights: Array[int] = []
	var total := 0
	for line in current.options:
		var height := 68 if str(line).length() > 40 else 47
		heights.append(height)
		total += height + 8
	var prompt_height := 64 if prompt.length() > 42 else 41
	var speaker := "我会怎么做"
	if current.skill in ["自身情绪识别与理解","他人情绪理解"]:
		speaker = "我心里想"
	elif current.skill == "共情回应":
		speaker = "我的回应"
	_open("question",speaker,total+prompt_height+57)
	UI.label(panel,prompt,Rect2(34,24,816,prompt_height),19)
	var y := 40 + prompt_height
	for i in 3:
		var b := _button(panel,"",Rect2(31,y,822,heights[i]),_respond.bind(i),false)
		var key := UI.label(b,str(i+1),Rect2(9,0,43,heights[i]),19,UI.TEAL)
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
	if int(current.id) == 17 and i == 1:
		_sit_together()
		return
	if school and index == 3:
		_show_school()
		school.resume_after(4,i)
		return
	_feedback(i)

func _sit_together() -> void:
	_open("quiet","展厅一角",178)
	stage.seated = true
	var line := UI.label(panel,"你在旁边坐下，等她慢慢开口。",Rect2(34,31,796,56),20)
	var skip := _button(panel,"继续",Rect2(655,106,190,46),_feedback.bind(1))
	# Bind the short sequence to the panel so leaving or skipping cancels it.
	var pause := line.create_tween()
	pause.tween_interval(1.5)
	pause.tween_callback(func():
		line.text = "远处的脚步声渐渐小了。她轻声说：“谢谢你在这里。”"
		stage.show_response(1)
	)
	pause.tween_interval(2.4)
	pause.tween_callback(skip.pressed.emit)

func _feedback(i: int, advice := false) -> void:
	var number := int(current.id)
	_open("feedback","阿朵" if advice else stage.moment,215 if advice else 181)
	if advice:
		Cast.add_portrait(panel,"阿朵",Cast.THINKING if chapter in [1,2,4] else Cast.CALM,Vector2(23,39),120)
		UI.label(panel,current.feedback[i],Rect2(159,26,688,102),19)
	else:
		if not stage.companion.is_empty():
			var mood := Cast.story_mood(stage.companion,number,i)
			Cast.add_portrait(panel,stage.companion,mood,Vector2(38,22),80)
			UI.label(panel,Reactions.MOMENTS[number][i],Rect2(144,22,700,80),20)
		else:
			UI.label(panel,Reactions.MOMENTS[number][i],Rect2(34,26,810,76),21)
	stage.show_response(i)
	var row := 141 if advice else 108
	_button(panel,"回到现场" if advice else "问问阿朵",Rect2(34,row,150,48),_feedback.bind(i,not advice),false)
	_button(panel,"换个做法",Rect2(478,row,159,48),_question,false)
	var next := "写下手记" if index+1 == story.items.size() else "继续故事"
	if number == 14:
		next = "收拾模型"
	elif number == 18 and i == 1:
		next = "听她讲画"
	_button(panel,next,Rect2(652,row,197,48),_commit)

func _commit() -> void:
	var number := int(current.id)
	if GameManager.Friends.BRANCHES.has(number):
		GameManager.remember_partner(GameManager.Friends.BRANCHES[number]+str(pick))
	answers.append({"item_id":int(current.id),"dimension":current.dimension,"skill":current.skill,"option":pick+1,"text":current.options[pick]})
	if int(current.id) == 7:
		observations.append(["我写了张气话满满的纸条。","我在枕头下放了一张白纸。","我写信请妈妈下次先问问我。"][pick])
	elif int(current.id) == 17:
		observations.append(["我转身离开，后来听到她叫我。","我坐在吴子涵身边，陪她等了一会儿。","我又问了一次，她想先静一静。"][pick])
	elif int(current.id) == 23:
		observations.append(["我请陈宇赶快删掉照片。","我私下告诉陈宇，这张照片可能让同学很难过。","我跟陈宇说，想发就发吧。"][pick])
	if int(current.id) == 14 or (int(current.id) == 18 and pick == 1):
		_play(int(current.id),false,true)
		return
	_advance()

func _advance() -> void:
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
	_open("complete",GameManager.student_name("我")+"的手记",214)
	UI.label(panel,"《%s》里，哪一刻让你最想再试一次？" % story.title,Rect2(34,27,812,55),22)
	UI.label(panel,"收下「%s」印章后，还能把「%s」摆到店里的纪念架上。" % [story.stamp,GameManager.KEEPSAKES[chapter]],Rect2(34,80,812,42),18)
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
	var hand_entry := summary
	if not school and not observations.is_empty():
		hand_entry = "".join(observations)+"\n最后，我选了："+str(answers.back().text)
	var count := GameManager.training_stamps.size() + (0 if GameManager.training_stamps.has(story.title) else 1)
	var ending := "「%s」印章  ·  %d / 5\n" % [story.stamp,count]
	ending += "五枚都齐了，回店来找我吧！" if count == 5 else "回店点右下角的纪念架，摆上今天的小物吧。"
	var echo_line: String = Reactions.AFTER[chapter][pick]
	if school and school.world.lent:
		echo_line = "“备用笔今天带好啦！”纪云月拍拍笔袋。"+echo_line
	var unlocks: Array[String] = ["闪电夹" if GameManager.student.get("look",0)==1 else "糖果夹","爱心信封","小屋徽章","画家帽","薄荷围巾"]
	if story.title not in GameManager.training_stamps:
		var prize: String = unlocks[chapter]
		if count == 5:
			prize += "和店员制服"
		ending += "\n更衣柜收到了"+prize+"！回店点「学生证 · 换装」试试吧。"
	form.start_settlement(story.title,{"perspective":summary,"diary":hand_entry,"reflection_prompt":story.reflection_prompt,"ending":ending,"echo":echo_line},answers.front().text,"",answers)
