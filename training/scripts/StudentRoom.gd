extends Control

const Avatar = preload("res://training/scripts/StudentAvatar.gd")
const UI = preload("res://training/scripts/JourneyUI.gd")
const Pet = preload("res://training/scripts/Tuantuan.gd")
const ROOM = preload("res://assets/bg/fitting_room.png")
const HOME := "res://shared/scenes/Home.tscn"
const STORE := "res://shared/scenes/Main.tscn"
const NAMES := ["小雨","小禾","晓星","豆豆","小满","果果","小橙","小风","小贝","七七","可可","小麦","乐乐","点点","小溪","云朵"]
const DIRECTIONS := [0,3,1,2]
var draft: Dictionary
var preview: Texture2D
var elapsed := 0.0
var turn := 0
var moving := false
var hair_by_look := Avatar.START_HAIR.duplicate()
var tab := 0
var first_visit := true
var editing := false
var leaving := false
var desk := Control.new()
var options := Control.new()
var card: Control
var classroom: Control
var class_label: Label
var nickname: LineEdit
var notice: Label
var hint: Label
var walk_button: Button
var tabs: Array[Button] = []
var choices: Array[Button] = []
var intro: Control
var step := 0
var since := 0.0
var who: Label
var words: Label
var advance: Button
var last_change := -10.0

func _ready() -> void:
	if not GameManager.is_training_mode():
		GameManager.change_scene_with_fade(HOME)
		set_process(false)
		set_process_unhandled_input(false)
		return
	texture_filter = TEXTURE_FILTER_NEAREST
	first_visit = GameManager.student.is_empty()
	draft = Avatar.DEFAULT.duplicate() if first_visit else GameManager.student.duplicate()
	var crossing := first_visit and GameManager.has_meta("town_look")
	if crossing:
		draft.look = GameManager.get_meta("town_look")
		draft.hair = hair_by_look[draft.look]
		GameManager.remove_meta("town_look")
	hair_by_look[draft.look] = draft.hair
	preview = Avatar.new().sheet(draft)
	_build_room()
	if crossing:
		_begin_mirror()
	elif first_visit:
		_edit()
	else:
		_student_card(false)

func _begin_mirror():
	desk.hide()
	intro = Control.new()
	intro.size = size
	add_child(intro)
	UI.badge(intro,"镜子里的另一个我",Rect2(22,18,205,44))
	_button(intro,"跳过剧情",Rect2(808,18,128,44),_finish_mirror)
	var panel = UI.frame(intro,Rect2(50,463,860,117))
	who = UI.label(panel,"你",Rect2(33,13,300,31),17,UI.TEAL)
	words = UI.label(panel,"唔……这是哪里？那面镜子好像在发光。",Rect2(33,43,594,59),19)
	advance = _button(panel,"走近镜子",Rect2(655,34,175,52),_next_mirror,true)
	advance.grab_focus()
	intro.modulate.a = 0
	intro.create_tween().tween_property(intro,"modulate:a",1.0,.4).set_delay(1.35)

func _next_mirror():
	if not intro or step==1 or step==5 or (step==0 and elapsed<1.35):
		return
	step += 1
	since = elapsed
	match step:
		1:
			advance.disabled = true
			advance.text = "走近镜子"
			words.text = "镜子里的影子也跟着我动了……"
		3:
			who.text = "团团"
			words.text = "欢迎来到心愿世界！我是团团。\n在这里，你可以决定自己想成为的样子。"
		4:
			words.text = "来吧，试试衣柜里的衣服！"
			advance.text = "打开衣柜"
		5:
			intro.hide()

func _finish_mirror():
	if not intro:
		return
	intro.queue_free()
	intro = null
	_edit()
	hint.text = "试试喜欢的衣服，\n再转个身看看吧！"
	_choose_tab(3)
	tabs[3].grab_focus()

func _mirror_scene():
	var dt = elapsed-since
	var walk = 0.0 if step==0 else (smoothstep(0,1.15,dt) if step==1 else 1.0)
	var zoom = smoothstep(0,.55,dt) if step==5 else 0.0
	var frame = int(dt*8)%4 if step==1 else 0
	var glow = .65+.3*sin(elapsed*4)
	for point in [Vector2(397,145),Vector2(559,228),Vector2(496,55)]:
		draw_rect(Rect2(point-Vector2(9,2),Vector2(18,4)),Color(1,1,.82,glow))
		draw_rect(Rect2(point-Vector2(2,9),Vector2(4,18)),Color(1,1,.82,glow))
	var reflection = Rect2(414-30*zoom,70+28*zoom,132+60*zoom,154+70*zoom)
	draw_texture_rect_region(preview,reflection,Avatar.region(0,frame),Color(1,1,1,smoothstep(.12,.8,walk)))
	var feet = 456-roundf(56*walk)+roundf(200*zoom)
	draw_texture_rect_region(preview,Rect2(408,feet-168,144,168),Avatar.region(1,frame))
	if step>=3:
		var hop = sin(PI*clampf(dt/.55,0,1)) if step==3 else 0.0
		draw_set_transform(Vector2(185,360-40*hop),0,Vector2(4,4))
		Pet.paint(self,Vector2.ZERO,elapsed,6 in GameManager.campus_stars)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	if step==0 and elapsed<1.5:
		var lid = 300*(1-smoothstep(.35,1.48,elapsed)) + 63*sin(PI*clampf((elapsed-.81)/.34,0,1))
		draw_rect(Rect2(0,0,960,lid),Color("211d35"))
		draw_rect(Rect2(0,600-lid,960,lid),Color("211d35"))

func _button(parent: Control, title: String, rect: Rect2, action: Callable, selected := false) -> Button:
	var b := Button.new()
	UI.dress(b,selected)
	b.position = rect.position
	b.size = rect.size
	b.text = title
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _label(parent: Control, title: String, rect: Rect2, fs := 18, tint := UI.INK) -> Label:
	var l := UI.label(parent,title,rect,fs,tint)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _build_room() -> void:
	add_child(desk)
	desk.size = size
	UI.badge(desk,"明珠小学   ·   新生报到" if first_visit else "心灵便利店   ·   更衣室",Rect2(20,16,238,46))
	_button(desk,"返回首页" if first_visit else "取消换装",Rect2(803,16,134,44),_exit)
	_button(desk,"‹",Rect2(281,176,48,49),_turn.bind(-1)).add_theme_font_size_override("font_size",28)
	_button(desk,"›",Rect2(631,176,48,49),_turn.bind(1)).add_theme_font_size_override("font_size",28)
	var bubble := Panel.new()
	bubble.position = Vector2(34,196)
	bubble.size = Vector2(224,83)
	bubble.add_theme_stylebox_override("panel",UI.tile(UI.CREAM,UI.INK,3,3))
	desk.add_child(bubble)
	hint = _label(bubble,"",Rect2(13,5,198,73),17)
	walk_button = _button(desk,"走两步",Rect2(695,304,107,46),_walk)
	_button(desk,"随机搭配",Rect2(811,304,127,46),_shuffle,true)
	var panel := UI.frame(desk,Rect2(14,369,932,219))
	for i in Avatar.TABS.size():
		tabs.append(_button(panel,Avatar.TABS[i],Rect2(27+148*i,-13,137,43),_choose_tab.bind(i)))
	panel.add_child(options)
	options.position = Vector2(0,40)
	options.size = Vector2(932,90)
	_label(panel,"昵称",Rect2(26,149,58,45),19)
	nickname = LineEdit.new()
	nickname.position = Vector2(92,147)
	nickname.size = Vector2(216,47)
	nickname.max_length = 6
	nickname.text = draft.name
	nickname.placeholder_text = "给自己起个昵称"
	nickname.alignment = HORIZONTAL_ALIGNMENT_CENTER
	nickname.add_theme_font_size_override("font_size",19)
	nickname.add_theme_color_override("font_color",UI.INK)
	nickname.add_theme_color_override("caret_color",UI.TEAL)
	nickname.add_theme_color_override("font_placeholder_color",Color("97694b"))
	nickname.add_theme_stylebox_override("normal",UI.tile(Color("fffdf0"),Color("c28d60")))
	nickname.add_theme_stylebox_override("focus",UI.tile(Color("fffdf0"),UI.TEAL,3))
	nickname.text_changed.connect(_typed)
	nickname.text_submitted.connect(func(_text): _review())
	panel.add_child(nickname)
	_button(panel,"帮我起名",Rect2(317,147,120,47),_random_name)
	notice = _label(panel,"",Rect2(447,135,253,72),16,UI.TEAL)
	_button(panel,"制作学生证" if first_visit else "预览学生证",Rect2(707,144,198,52),_review,true)

func _edit() -> void:
	if card:
		remove_child(card)
		card.queue_free()
		card = null
	editing = true
	desk.show()
	_typed(nickname.text)
	hint.text = "我是团团！选个模样，\n一起去校园玩吧！" if first_visit else "新衣服、新发型，\n今天想怎么搭配？"
	_choose_tab(tab)

func _typed(value: String) -> void:
	draft.name = value.strip_edges()
	notice.text = "用昵称就好，最多 6 个字"
	notice.add_theme_color_override("font_color",UI.TEAL)
	if not draft.name.is_empty() and not Avatar.valid_name(draft.name):
		notice.text = "请用汉字、字母或数字"
		notice.add_theme_color_override("font_color",Color("a03c28"))

func _random_name() -> void:
	var index := NAMES.find(draft.name)
	nickname.text = NAMES.pick_random() if index<0 else NAMES[(index+randi_range(1,NAMES.size()-1))%NAMES.size()]
	_typed(nickname.text)
	hint.text = draft.name+"，你好呀！"

func _available(key: String, index: int) -> bool:
	return Avatar.available(key,index,GameManager.TRAINING_TITLES,GameManager.training_stamps,GameManager.campus_stars)

func _choose_tab(index: int) -> void:
	tab = index
	for i in tabs.size():
		UI.dress(tabs[i],i==index)
	var key: String = Avatar.KEYS[tab]
	turn = 2 if key == "bag" else 0
	for child in options.get_children():
		options.remove_child(child)
		child.queue_free()
	choices.clear()
	var count: int = Avatar.STYLES[key].size()
	var spacing := mini(151,888/count)
	var left := (932-count*spacing)/2
	for i in count:
		var unlocked := _available(key,i)
		var rect := Rect2(left+spacing*i+4,0,spacing-8,91)
		var b := _button(options,"",rect,_try_on.bind(i),i==draft[key])
		choices.append(b)
		var example := draft.duplicate()
		example[key] = i
		if key in ["hair","color"]:
			example.extra = 0
		if key == "look":
			example.hair = hair_by_look[i]
		var swatch := TextureRect.new()
		var crop := AtlasTexture.new()
		crop.atlas = Avatar.new().sheet(example)
		crop.region = Avatar.region(1 if key=="bag" else 0)
		swatch.texture = crop
		swatch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		swatch.position = Vector2((rect.size.x-48)/2.0,4)
		swatch.size = Vector2(48,56)
		swatch.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(swatch)
		var title := Avatar.style_name(key,i,draft.look)
		var label := _label(b,title,Rect2(1,56,rect.size.x-2,31),16)
		label.name = "Title"
		if not unlocked:
			swatch.modulate = Color("968b87")
			b.tooltip_text = _unlock_note(key,i)
			var lock := Control.new()
			lock.mouse_filter = MOUSE_FILTER_IGNORE
			lock.position = Vector2(rect.size.x-26,9)
			b.add_child(lock)
			lock.draw.connect(_draw_lock.bind(lock))
	_mark_selection()

func _draw_lock(lock: Control) -> void:
	lock.draw_rect(Rect2(3,0,10,11),UI.INK,false,2)
	lock.draw_rect(Rect2(0,6,16,13),UI.INK)
	lock.draw_rect(Rect2(2,8,12,9),UI.GOLD)
	lock.draw_rect(Rect2(7,10,3,5),UI.INK)

func _mark_selection() -> void:
	for i in choices.size():
		var selected: bool = draft[Avatar.KEYS[tab]] == i
		UI.dress(choices[i],selected)
		choices[i].get_node("Title").add_theme_color_override("font_color",UI.CREAM if selected else UI.INK)

func _unlock_note(key: String, i: int) -> String:
	var goal := Avatar.reward(key,i)
	if goal == 5:
		return "集齐五枚故事印章，\n领取店员制服！"
	if goal == 6:
		return "在校园找到三颗星星，\n领取团团背包！"
	return "完成《"+GameManager.TRAINING_TITLES[goal]+"》\n就能带回这件装扮！"

func _try_on(index: int) -> void:
	var key: String = Avatar.KEYS[tab]
	if not _available(key,index):
		hint.text = _unlock_note(key,index)
		return
	if key == "look":
		draft.hair = hair_by_look[index]
	elif key == "hair":
		hair_by_look[draft.look] = index
	draft[key] = index
	turn = 2 if key=="bag" else 0
	hint.text = ["发型和衣服随便搭，\n你喜欢就好！","看，头发跟着跳起来啦！","镜子里的颜色好漂亮！","要不要走两步看看？","我也想试一试！","转过身看看书包吧！"][tab]
	_refresh()
	_mark_selection()

func _refresh() -> void:
	preview = Avatar.new().sheet(draft)
	last_change = elapsed

func _shuffle() -> void:
	for key in Avatar.KEYS:
		if key == "look":
			continue
		var pool := []
		for i in Avatar.STYLES[key].size():
			if _available(key,i):
				pool.append(i)
		draft[key] = pool.pick_random()
	hair_by_look[draft.look] = draft.hair
	_refresh()
	_choose_tab(tab)
	hint.text = "猜猜看，下一套\n会是什么样子？"

func _turn(direction: int) -> void:
	turn = posmod(turn+direction,4)

func _walk() -> void:
	moving = not moving
	walk_button.text = "停下来" if moving else "走两步"

func _process(delta: float) -> void:
	elapsed += delta
	if intro:
		if step==1 and elapsed-since>=1.15:
			step = 2
			words.text = "咦？镜子里的这个人……是我吗？"
			advance.disabled = false
			advance.text = "继续  ›"
			advance.grab_focus()
		elif step==5 and elapsed-since>=.55:
			_finish_mirror()
	queue_redraw()

func _draw() -> void:
	if not preview:
		return
	draw_texture_rect(ROOM,Rect2(0,0,960,600),false)
	if intro:
		_mirror_scene()
		return
	if not editing:
		return
	var jump := sin(clampf((elapsed-last_change)/0.35,0,1)*PI)
	var frame := int(elapsed*7)%4 if moving else 0
	var offset := roundf(18*sin(elapsed*3)) if moving else 0.0
	draw_texture_rect_region(preview,Rect2(384+offset,98-roundf(14*jump),192,224),Avatar.region(DIRECTIONS[turn],frame))
	draw_set_transform(Vector2(185,360-18*jump),0,Vector2(4,4))
	Pet.paint(self,Vector2.ZERO,elapsed,6 in GameManager.campus_stars)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _review() -> void:
	if not editing:
		return
	_typed(nickname.text)
	if not Avatar.valid_name(draft.name):
		notice.text = "先填昵称，或点「帮我起名」" if draft.name.is_empty() else "请用汉字、字母或数字"
		notice.add_theme_color_override("font_color",Color("a03c28"))
		nickname.grab_focus()
		return
	nickname.release_focus()
	_student_card(true)

func _student_card(confirming: bool) -> void:
	editing = false
	desk.hide()
	var shade := ColorRect.new()
	shade.color = Color("281d2a85")
	shade.size = size
	add_child(shade)
	card = shade
	var panel := UI.frame(card,Rect2(148,88,664,421))
	UI.badge(panel,"明珠小学   ·   学生证",Rect2(205,-23,254,53))
	var photo := Panel.new()
	photo.position = Vector2(45,65)
	photo.size = Vector2(187,242)
	photo.add_theme_stylebox_override("panel",UI.tile(Color("b6ddcb"),UI.INK,4,4))
	panel.add_child(photo)
	var portrait := TextureRect.new()
	var region := AtlasTexture.new()
	region.atlas = preview
	region.region = Avatar.region(0)
	portrait.texture = region
	portrait.position = Vector2(10,23)
	portrait.size = Vector2(168,196)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.add_child(portrait)
	UI.label(panel,draft.name,Rect2(273,55,343,59),33,UI.TEAL)
	class_label = UI.label(panel,_class_text(),Rect2(275,116,215,40),20)
	_button(panel,"选班级",Rect2(495,112,113,42),_choose_class)
	UI.label(panel,"校园搭档     团团",Rect2(275,163,342,34),18)
	UI.label(panel,"成长印章     %d / 5       星星   %d / 3" % [GameManager.training_stamps.size(),GameManager.campus_stars.size()],Rect2(275,201,373,36),18)
	for i in 5:
		var done: bool = GameManager.TRAINING_TITLES[i] in GameManager.training_stamps
		var stamp := Panel.new()
		stamp.position = Vector2(275+66*i,248)
		stamp.size = Vector2(56,51)
		stamp.add_theme_stylebox_override("panel",UI.tile(UI.TEAL if done else Color("f1dbb5"),Color("9d734f"),2))
		panel.add_child(stamp)
		_label(stamp,["校园","家庭","同伴","关心","社交"][i],Rect2(0,0,56,51),17,UI.CREAM if done else Color("886b53"))
	if confirming:
		_button(panel,"再改一改",Rect2(47,338,190,52),_edit)
		_button(panel,"领证出发" if first_visit else "保存并回店",Rect2(360,338,255,52),_save,true)
	else:
		_button(panel,"回到小店",Rect2(47,338,190,52),_exit)
		_button(panel,"打开更衣柜",Rect2(360,338,255,52),_edit,true)
	card.set_meta("confirming",confirming)

func _class_text() -> String:
	var label: String = (Avatar.GRADES[draft.grade]+"  "+Avatar.CLASSES[draft.group]).strip_edges()
	return "明珠小学学生" if label.is_empty() else label

func _choose_class() -> void:
	if classroom:
		return
	var shade := ColorRect.new()
	shade.size = size
	shade.color = Color("251822aa")
	card.add_child(shade)
	classroom = shade
	var panel := UI.frame(shade,Rect2(120,134,720,332))
	UI.badge(panel,"我的校园班级",Rect2(245,-22,230,46))
	_label(panel,"选一个喜欢的游戏班级吧，年级和班级都可以不填。",Rect2(25,34,670,43))
	var picks := {"grade":draft.grade,"group":draft.group}
	for row in 2:
		var key := "grade" if row == 0 else "group"
		var names := Avatar.GRADES if row == 0 else Avatar.CLASSES
		var buttons: Array[Button] = []
		for i in range(1,names.size()):
			var rect := Rect2(34+(i-1)*110,92+row*69,101,51)
			var b := _button(panel,names[i],rect,_pick_class.bind(picks,key,i,buttons),i==picks[key])
			buttons.append(b)
	_button(panel,"取消",Rect2(35,251,125,49),_close_class)
	_label(panel,"再点一次可以取消选择",Rect2(165,251,332,49),16,UI.TEAL)
	_button(panel,"确认班级",Rect2(500,251,183,49),_apply_class.bind(picks),true)

func _pick_class(picks: Dictionary, key: String, index: int, buttons: Array[Button]) -> void:
	picks[key] = 0 if picks[key] == index else index
	for i in buttons.size():
		UI.dress(buttons[i],picks[key]==i+1)

func _close_class() -> void:
	card.remove_child(classroom)
	classroom.queue_free()
	classroom = null

func _apply_class(picks: Dictionary) -> void:
	_close_class()
	if draft.grade == picks.grade and draft.group == picks.group:
		return
	draft.grade = picks.grade
	draft.group = picks.group
	if card.get_meta("confirming"):
		class_label.text = _class_text()
	else:
		# Existing cards can change class directly without opening the wardrobe.
		if not GameManager.register_student(draft):
			draft = GameManager.student.duplicate()
			class_label.text = "保存失败，请重试"
			return
		class_label.text = _class_text()

func _save() -> void:
	if leaving:
		return
	if not GameManager.register_student(draft):
		_edit()
		notice.text = "保存失败，请检查存储空间"
		return
	leaving = true
	if first_visit and not GameManager.opening_seen:
		GameManager.change_scene_with_fade("res://shared/scenes/Opening.tscn")
	else:
		if first_visit:
			GameManager.play_doorbell()
		GameManager.change_scene_with_fade(STORE,true)

func _exit() -> void:
	if not leaving:
		leaving = true
		GameManager.change_scene_with_fade(HOME if first_visit else STORE,true)

func _unhandled_input(event: InputEvent) -> void:
	if intro:
		if event.is_action_pressed("ui_cancel"):
			_finish_mirror()
		elif event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E):
			_next_mirror()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if classroom:
			_close_class()
		elif card and card.get_meta("confirming"):
			_edit()
		else:
			_exit()
		get_viewport().set_input_as_handled()
