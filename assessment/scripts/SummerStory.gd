extends "res://assessment/scripts/AssessmentFull.gd"

const Cast = preload("res://assessment/scripts/SummerCast.gd")
const SEAT = Vector2(239,395)
const LEFT_SEAT = Vector2(296,393)
var chapter
var sounds := AudioStreamPlayer.new()
var kids := []
var departure: Tween
var hero
var layer: Control
var action: Button
var target := Vector2.ZERO
const Layout = preload("res://assessment/scripts/StoryLayout.gd")
const Chat = preload("res://assessment/scripts/StoryChat.gd")
const Chart = preload("res://assessment/scripts/AbilityChart.gd")
var clock_label:Label
var begin_ms := -1
var duration_ms := -1
var phase := ""
var chat
var chart_view
var action_event := {}
var last_line := ""
var offer_box:Control
signal resumed_story
var elapsed := 0.0
var auto_walk := false
var demo := false
var unlock := 0

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	GameManager.set_input_locked(false)
	demo = "--summer" in OS.get_cmdline_user_args()
	_stories = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)).stories
	if !demo:
		if _record_path_override.is_empty() and UI.demo_path()!="":
			_record_path_override = UI.demo_path()
			_final_path_override = _record_path_override+".result"
		for i in _stories.size():
			if _stories[i].id == GameManager.selected_assessment_story:
				_story_index = i
	_story = _stories[_story_index]
	add_child(sounds)
	sounds.volume_db = -12
	_items = _story.items
	_background = $Background
	_background.texture = preload("res://assessment/art/court.png")
	$Shade.hide()
	_background.z_index = -6
	_story_stage = Control.new()
	_story_stage.z_index = -5
	add_child(_story_stage)
	_story_stage.draw.connect(weather)
	layer = Control.new()
	add_child(layer)
	_build_ui()
	_progress.reparent(panel,false)
	_progress.add_theme_stylebox_override("normal",UI.box(UI.TEAL,UI.INK,2))
	clock_label = UI.label(self,Rect2(126,12,82,34),"00:00",17,UI.PAPER)
	clock_label.add_theme_stylebox_override("normal",UI.box(Color("243731dc"),UI.INK,0))
	clock_label.visible = !demo
	if !demo:
		begin_ms = Time.get_ticks_msec()
	_progress.hide()
	_back.text = "重新开始" if demo else "回到小镇"
	panel.hide()
	action = UI.button(self,Rect2(0,0,168,40),"",advance)
	action.hide()
	if demo:
		_record_path_override = "user://summer_demo_%d.json" % int(Time.get_unix_time_from_system()*1000)
		_final_path_override = _record_path_override+".result"
		choose()
	else:
		if _story_index==0:
			start(int(GameManager.assessment_avatar == UI.GIRL))
		else:
			match _story_index:
				1: chapter = preload("res://assessment/scripts/TeamStory.gd").new()
				2: chapter = preload("res://assessment/scripts/MovingStory.gd").new()
				3: chapter = preload("res://assessment/scripts/FestivalStory.gd").new()
				4: chapter = preload("res://assessment/scripts/BirthdayStory.gd").new()
				_: chapter = preload("res://assessment/scripts/StoryScenes.gd").new()
			add_child(chapter)
			chapter.setup(self)

func play_sound(i:int):
	if !GameManager.audio_enabled:
		return
	sounds.stream = load("res://assessment/audio/chapter%d.wav"%i)
	sounds.volume_db = [-19,1,0,-2,6][i]
	sounds.play()

func actor(parent,role:int,point:Vector2,zoom:float):
	var kid = Cast.new()
	kid.role = role
	kid.position = point
	kid.scale = Vector2.ONE*zoom
	kid.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(kid)
	if parent == _story_stage:
		var tag = UI.label(kid,Rect2(0,0,54,23),Cast.NAMES[role],14,UI.PAPER)
		tag.scale = Vector2.ONE/zoom
		tag.position = Vector2(-27/zoom,-31-23/zoom)
		tag.mouse_filter = MOUSE_FILTER_IGNORE
		tag.add_theme_stylebox_override("normal",UI.box(UI.TEAL if role<2 else Color("392e3be6"),UI.PAPER,1,7))
	return kid

func choose():
	phase = "choose"
	$Shade.show()
	var card = UI.panel(layer,Rect2(245,108,470,374))
	UI.label(card,Rect2(0,25,470,44),"夏日计划",31,UI.TEAL)
	UI.label(card,Rect2(0,77,470,32),"快放暑假了，今天你要和朋友们商量去哪儿玩。",16)
	for i in 2:
		actor(card,i,Vector2(132+i*206,270),5)
		UI.button(card,Rect2(48+i*206,294,168,46),["男生","女生"][i],start.bind(i))
	_back.hide()

func clear_layer():
	for node in layer.get_children():
		layer.remove_child(node)
		node.queue_free()

func start(role:int):
	begin_ms = Time.get_ticks_msec()
	clock_label.show()
	play_sound(0)
	clear_layer()
	_back.show()
	$Shade.hide()
	GameManager.assessment_avatar = UI.GIRL if role else UI.BOY
	_started_at = Time.get_datetime_string_from_system(true)
	hero = actor(_story_stage,role,Vector2(92,450),3.6)
	kids = [hero]
	for i in 4:
		kids.append(actor(_story_stage,i+2,[Vector2(373,280),Vector2(556,280),Vector2(651,393),Vector2(768,372)][i],3.55))
	kids[3].seated = true
	kids[3].facing = -1
	kids[4].facing = -1
	phase = "approach"
	target = hero.position
	var hint = UI.panel(layer,Rect2(276,531,408,43),UI.TEAL)
	UI.label(hint,Rect2(0,0,408,43),"点击光点走近朋友   ·   也可用方向键移动，E 互动",15,UI.PAPER)

func weather():
	for i in range(22 if !chapter or chapter.location=="show" else 10):
		var x = fmod(i*137+elapsed*19+20*sin(elapsed+i),960)
		var y = fmod(41*i+elapsed*(14+i%7),600)
		_story_stage.draw_rect(Rect2(x,y,5,3),Color("ffcee1bf") if i%2 and (!chapter or chapter.location=="show") else Color("fff5bd93"))
	if phase in ["approach","fold"]:
		var p = Vector2(292,330) if phase=="approach" else Vector2(454,351)
		var radius = 14+sin(elapsed*4)*4
		_story_stage.draw_circle(p,radius+7,Color("ffaf3577"))
		_story_stage.draw_circle(p,radius,Color("fff9bb99"))
		for v in [Vector2.RIGHT,Vector2.DOWN]:
			_story_stage.draw_line(p-v*radius,p+v*radius,Color.WHITE,5)

func _process(delta):
	if begin_ms>=0 and duration_ms<0:
		clock_label.text = Chart.time_label(Time.get_ticks_msec()-begin_ms)
	elapsed += delta
	_story_stage.queue_redraw()
	if phase!="approach" or _confirm:
		return
	var axis = Vector2(int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)))
	if axis.length()>0:
		auto_walk = false
		target = (hero.position+axis.normalized()*230*delta).clamp(Vector2(40,282),Vector2(248,504))
	var old:Vector2 = hero.position
	hero.position = old.move_toward(target,230*delta)
	hero.pose = "walk" if old!=hero.position else ""
	hero.facing = -1 if old.x>hero.position.x else 1
	hero.queue_redraw()
	action.visible = hero.position.distance_to(SEAT)<48
	action.position = Vector2(160,430)
	action.text = "打招呼   E"
	if auto_walk and hero.position==SEAT:
		advance()

func _input(event: InputEvent):
	if phase=="invite" and !_confirm and event is InputEventKey and event.pressed and !event.echo and event.keycode==KEY_E:
		get_viewport().set_input_as_handled()
		continue_story()
		return
	if phase!="question" or !panel.visible or _confirm or not event is InputEventKey or !event.pressed:
		return
	if event.keycode not in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_KP_ENTER]:
		return
	var focused = get_viewport().gui_get_focus_owner()
	var rows = _options.get_children()
	var current = rows.find(focused)
	if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		if current>=0 and !event.echo:
			_on_option_pressed(current)
		elif current<0 and focused!=null:
			return
	else:
		var down = event.keycode in [KEY_DOWN,KEY_RIGHT]
		var first = roundi(float(_option_scroll.scroll_vertical)/(rows[0].size.y+4))
		var index = current+(1 if down else -1) if current>=0 else first+(0 if down else 4)
		var row = rows[clampi(index,0,rows.size()-1)]
		row.grab_focus()
		_option_scroll.ensure_control_visible(row)
	get_viewport().set_input_as_handled()

func _unhandled_input(event):
	if is_instance_valid(chart_view) or phase in ["chat","invite"]:
		return
	if phase in ["explore","flip","practice","birthday"]:
		chapter.input(event)
		return
	if _confirm or Time.get_ticks_msec()<unlock:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if phase in ["object","resume"] and Rect2(chapter.prop.position-Vector2(110,150),Vector2(220,180)).has_point(event.position):
			advance()
		elif phase=="approach":
			auto_walk = event.position.distance_to(SEAT)<110 or event.position.x>320
			target = SEAT if auto_walk else event.position.clamp(Vector2(40,282),Vector2(248,504))
		elif phase=="fold" and Rect2(345,308,235,122).has_point(event.position):
			advance()
	if event is InputEventKey and event.pressed and !event.echo:
		if event.keycode==KEY_E or event.keycode==KEY_SPACE:
			if phase=="approach" and !action.visible:
				target = SEAT
				auto_walk = true
			elif action.visible:
				advance()
			elif panel.visible and _next.visible:
				_on_next_pressed()
		elif phase=="question" and panel.visible and event.keycode>=KEY_1 and event.keycode<=KEY_5:
			_on_option_pressed(event.keycode-KEY_1)

func cue(state:String,caption:String):
	phase = state
	action.text = caption
	action.position = Vector2(396,505)
	action.show()
	unlock = Time.get_ticks_msec()+260

func say(who:String,line:String):
	clear_layer()
	var actors = chapter.people.values() if chapter else kids
	for actor_node in actors:
		if is_instance_valid(actor_node) and actor_node.is_visible_in_tree() and Cast.NAMES[actor_node.role]==who:
			Layout.bubble(layer,actor_node,who,line,actors)
			return
	var card = UI.panel(layer,Rect2(148,442,664,104))
	UI.label(card,Rect2(15,9,634,30),who,17,UI.RUST)
	UI.label(card,Rect2(12,40,640,48),line,18)

func pause(seconds:float):
	await get_tree().create_timer(seconds).timeout
	while _confirm:
		await get_tree().process_frame

func imagine(person, destination:String, line:String):
	say(Cast.NAMES[person.role],line)
	await pause(1.85)
	layer.get_child(0).hide()
	var anchor:Vector2 = person.position+Vector2(0,-146)
	var direction := 1 if person==kids[3] else -1
	for i in 2:
		var diameter := 10+i*6
		var point := anchor+Vector2(direction*(12+15*i),-12-17*i)
		var dot = UI.panel(layer,Rect2(point-Vector2.ONE*diameter/2,Vector2.ONE*diameter))
		dot.add_theme_stylebox_override("panel",UI.box(UI.PAPER,UI.INK,2,diameter/2))
		await pause(.13)
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture_filter = TEXTURE_FILTER_NEAREST
	picture.texture = load("res://assessment/art/summer_"+destination+".png")
	var effect := ShaderMaterial.new()
	effect.shader = preload("res://assessment/art/summer_water.gdshader")
	effect.set_shader_parameter("camp",destination=="camp")
	picture.material = effect
	var origin := anchor+Vector2(direction*88-104,-174)
	UI.place(layer,picture,Rect2(origin,Vector2(208,130)))
	layer.move_child(layer.get_child(0),-1)
	picture.modulate.a = 0
	await create_tween().tween_property(picture,"modulate:a",1.0,.32).finished
	await pause(1.08)
	var expand = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	expand.tween_property(picture,"position",Vector2.ZERO,.78)
	expand.tween_property(picture,"size",Vector2(960,600),.78)
	expand.tween_method(func(value): effect.set_shader_parameter("frame",value),1.0,0.0,.78)
	await expand.finished
	await pause(2.25)
	await create_tween().tween_property(picture,"modulate:a",0.0,.32).finished
	clear_layer()
	await pause(.7)

func advance():
	if _confirm or Time.get_ticks_msec()<unlock:
		return
	var state = phase
	phase = "playing"
	action.hide()
	clear_layer()
	match state:
		"resume":
			chapter.resumed.emit()
			return
		"object":
			chapter.play()
			return
		"collect":
			_finish_story()
			return
		"approach":
			hero.facing = 1
			hero.pose = "walk"
			var sit = create_tween()
			sit.tween_property(hero,"position",LEFT_SEAT-Vector2(0,8),.24)
			sit.tween_property(hero,"position",LEFT_SEAT,.12)
			await sit.finished
			hero.seated = true
			hero.pose = "wave"
			say(Cast.NAMES[hero.role],"嗨，大家好！")
			await pause(1.15)
			hero.pose = ""
			hero.queue_redraw()
			clear_layer()
			await pause(.85)
		"fold":
			kids[3].pose = "map"
			await pause(.55)
			await imagine(kids[3],"beach","我亲戚在海边有住处，可以借给我们住一个星期！")
			kids[3].pose = ""
			await imagine(hero,"camp","要不，我们去山里露营吧？")
			say("小雨","这是什么破主意！")
			await pause(1.6)
		"ask":
			kids[3].pose = ""
			kids[3].queue_redraw()
			kids[1].pose = "talk"
			say("小阳","你想去海边，不就是想拍照炫耀一下吗？")
			await pause(2.6)
			clear_layer()
			kids[3].queue_redraw()
			await pause(.75)
			kids[1].pose = ""
			kids[1].queue_redraw()
		"debate":
			var debate := [
				[2,"去海边待几天挺好的呀！",1.7],
				[1,"我倒觉得去山里露营更好。",1.7],
				[2,"可海边连住的地方都有了呀！",1.6],
				[1,"那也得听听想去露营的人怎么说吧！",1.9],
			]
			for turn in debate:
				var speaker = kids[turn[0]]
				speaker.pose = "talk"
				say(Cast.NAMES[speaker.role],turn[1])
				await pause(turn[2])
				speaker.pose = ""
		"road":
			say("散场","大家没能商量好，最后决定分成两组，分别出游。")
			await pause(2.5)
			clear_layer()
			_background.texture = preload("res://assessment/art/fork.png")
			for kid in kids.slice(1,4):
				kid.hide()
			var walk = create_tween().set_parallel()
			for kid in [hero,kids[4]]:
				kid.seated = false
				kid.position = Vector2(80 if kid==hero else 180,368)
				kid.facing = 1
				kid.pose = "walk"
				walk.tween_property(kid,"position:x",kid.position.x+320,2.1)
			await pause(2.2)
			for kid in [hero,kids[4]]:
				kid.pose = ""
				kid.facing = 1 if kid==hero else -1
				kid.queue_redraw()
			say("浩浩","不能一起去了，我又生气又伤心。")
			await pause(2.25)
		"album":
			_finish_story()
			return
		_:
			return
	clear_layer()
	_index += 1
	_show_item()

func _layout(compact:bool):
	panel.position.x = 140
	panel.size.x = 680
	badge.position.x = 16
	panel.get_node("Collapse").position.x = 590
	_progress.hide()
	super(compact)

func _show_item():
	clear_layer()
	super()
	_delay.stop()
	_option_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Layout.arrange(self)
	_speaker.text = "此刻的你" if chapter or _index>=6 else ["心里想","回应小雨","小雨的感受","我的感受","我的行动","回应浩浩"][_index]
	_progress.show()
	phase = "question"
	unlock = Time.get_ticks_msec()+300
	_reveal()

func _on_option_pressed(choice:int):
	if phase!="question" or Time.get_ticks_msec()<unlock or _confirm:
		return
	phase = "reply"
	super(choice)
	unlock = Time.get_ticks_msec()+380
	_mini.hide()
	_prompt.position.x = 20
	_prompt.size = Vector2(640,68)
	if chapter:
		chapter.respond(choice)
		return
	_next.text = ["看看桌上","听小阳说","继续讨论","接下来呢","和浩浩离开","走到岔路口"][_index]
	if _index in [0,2,3]:
		_speaker.text = "心里想"
		_prompt.text = _items[_index].options[choice]
	if _index in [1,5]:
		first_response()
		return
	if _index==4:
		_speaker.text = "此刻的你"
		_prompt.text = _items[_index].options[choice]
		hero.pose = ["walk","phone","talk","walk","breathe"][choice]
		if choice in [0,3]:
			hero.seated = false
			hero.facing = -1
			departure = create_tween()
			departure.tween_property(hero,"position",LEFT_SEAT-Vector2(12,8),.12)
			departure.tween_property(hero,"position",SEAT,.22)
			departure.tween_property(hero,"position:x",80,.7)
			departure.tween_callback(func(): hero.pose = "")

func _on_next_pressed():
	if _confirm or Time.get_ticks_msec()<unlock:
		return
	if _finished or !_pending_record.is_empty():
		super()
		return
	if phase!="reply":
		return
	_stamp += 1
	panel.hide()
	_toggle.hide()
	_progress.hide()
	phase = "playing"
	if chapter:
		chapter.prepare()
		return
	if departure and departure.is_running():
		await departure.finished
	hero.pose = ""
	hero.queue_redraw()
	match _index:
		0: cue("fold","展开旅行折页   E")
		1,2,3:
			phase = ["ask","debate","decision"][_index-1]
			if _index==3:
				_index += 1
				_show_item()
			else:
				advance()
		4:
			if _selected_option==3:
				hero.facing = 1
				hero.pose = "walk"
				create_tween().tween_property(hero,"position:x",SEAT.x,.9)
				await pause(1.0)
				hero.pose = "talk"
				say(Cast.NAMES[hero.role],"大家先别吵了。")
				await pause(1.3)
			if _selected_option in [1,2,3]:
				var reactions = memory.ACTIONS[_selected_option]
				action_event = {"prompt":"你是浩浩。大家正在为出游地点争论。"+reactions[0],"fallback":reactions[1]}
				_prompt.text = reactions[1]
				if story_ai_enabled():
					_prompt.text = "……"
					_request_line(action_event,_stamp)
					get_tree().create_timer(4.0).timeout.connect(_timeout.bind(action_event,_stamp))
					while _prompt.text=="……":
						await pause(.1)
				await invite(5,_prompt.text)
				_stamp += 1
			phase = "road"
			advance()
		5:
			for kid in [hero,kids[4]]:
				kid.pose = "walk"
				kid.facing = 1
				create_tween().tween_property(kid,"position:x",kid.position.x+185,1.25)
			await pause(1.3)
			for kid in [hero,kids[4]]:
				kid.pose = ""
				kid.queue_redraw()
			cue("album","收好旅行折页   E")

func _finish_story():
	duration_ms = Time.get_ticks_msec()-begin_ms
	clock_label.text = Chart.time_label(duration_ms)
	super()

func _save_record(record:Dictionary) -> bool:
	record["duration_ms"] = duration_ms
	if _story_index==4:
		record["card_style"] = chapter.card_style()
	return super(record)

func _show_saved():
	super()
	_progress.hide()
	$Shade.show()
	_story_stage.hide()
	clear_layer()
	var page = UI.panel(layer,Rect2(211,88,538,316))
	UI.label(page,Rect2(0,18,538,48),UI.TITLES[_story_index]+"  ·  纪念册",25,UI.TEAL)
	UI.button(panel,Rect2(18,113,150,34),"找大家聊聊",open_chat.bind(-1))
	var path = _record_path_override if !_record_path_override.is_empty() else GameManager.ASSESSMENT_PROGRESS_PATH
	var records = GameManager.load_assessment_progress(path).get("stories",{})
	var summary = Chart.summary(_stories,records)
	if !summary.is_empty():
		UI.button(panel,Rect2(180,113,167,34),"小镇成长手账",show_chart.bind(summary,records),true)
		show_chart(summary,records)
	_next.show()
	if chapter:
		chapter.album(page)
		_prompt.text = "本篇已完成，%d 次选择都已保存。"%_items.size()
		_next.text = "回到小镇"
		phase = "saved"
		return
	for i in 2:
		var photo = TextureRect.new()
		photo.texture = load("res://assessment/art/summer_"+["beach","camp"][i]+".png")
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		UI.place(page,photo,Rect2(32+241*i,90,230,134))
		photo.rotation = -.04 if i==0 else .04
	UI.label(page,Rect2(0,250,538,40),"旅行折页已夹好    ·    下一页是演出报名表",17)
	_prompt.text = "夏日计划已完成，六次选择都已保存。"
	_next.text = "重新体验" if demo else "回到小镇"
	phase = "saved"

func _exit_tree():
	sounds.stop()

func _return_to_store():
	if demo:
		get_tree().reload_current_scene()
	else:
		super()



func show_chart(summary,records):
	if is_instance_valid(chart_view):
		return
	chart_view = Chart.new()
	add_child(chart_view)
	chart_view.setup(summary,records,_stories)
	chart_view.accepted.connect(func():
		GameManager.set_meta("town_invited",true)
		_delay.stop()
		_busy = true
		GameManager.change_scene_with_fade("res://assessment/scenes/Town.tscn")
	,CONNECT_ONE_SHOT)

func first_response():
	phase = "playing"
	panel.hide()
	_toggle.hide()
	var role = 4 if _index==1 else 5
	var lines = ["","你为什么觉得这个主意那么糟？","我明白了。我提议露营，是因为大家能一起搭帐篷。","哼，你的主意又能好到哪儿去？","你不喜欢去山里，我也不喜欢去海边。"] if role==4 else ["别担心，总会有办法的。","你看看我们交的都是些什么朋友！","硬拉大家去不想去的地方，只会弄得更糟。","咱们要是能把山搬到海边就好了。","明明是朋友，连去哪儿玩都商量不好，真让人失望。"]
	if role==4 and _selected_option==2:
		say("小雨","我怕夜里住帐篷会冷。")
		await pause(1.8)
	var words:String = lines[_selected_option]
	if words!="":
		hero.pose = "talk"
		say("你",words)
		await pause(clampf(.13*words.length()+.5,1.6,4))
		hero.pose = ""
	else:
		await pause(1.1)
	clear_layer()
	while _prompt.text=="……":
		await pause(.1)
	await invite(role,_prompt.text)
	phase = "reply"
	unlock = 0
	_on_next_pressed()

func invite(role:int,words:String):
	phase = "invite"
	_toggle.hide()
	last_line = words
	say(Cast.NAMES[role],words)
	offer_box = Control.new()
	add_child(offer_box)
	UI.button(offer_box,Rect2(246,528,221,46),"和"+Cast.NAMES[role]+"再聊聊",open_chat.bind(role),true)
	UI.button(offer_box,Rect2(481,528,224,46),"继续故事   E",continue_story)
	await resumed_story
	phase = "playing"
	clear_layer()

func continue_story():
	if phase!="invite" or _confirm:
		return
	offer_box.queue_free()
	resumed_story.emit()

func open_chat(role:int):
	if phase not in ["invite","saved"] or _confirm or is_instance_valid(chart_view):
		return
	var previous = phase
	phase = "chat"
	chat = Chat.new()
	add_child(chat)
	var context = ""
	if role>=0 and _items[_index].id=="Ex5":
		context = action_event.prompt
	elif role>=0:
		var beat = memory.BEATS[_items[_index].id]
		context = beat[1]+"。"+beat[2+_selected_option][0]
	chat.setup(self,role,last_line,context)
	await chat.dismissed
	phase = previous
	if previous=="invite":
		continue_story()
