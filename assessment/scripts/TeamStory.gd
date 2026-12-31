extends Node

const UI = preload("res://assessment/scripts/StoryUI.gd")
const Furniture = preload("res://assessment/scripts/TeamFurniture.gd")
const Cast = preload("res://assessment/scripts/SummerCast.gd")
const WALK_SPEED = 238.0
var game
var location := ""
var world:Control
var people := {}
var obstacles:Array[Rect2] = []
var points := {}
var route := PackedVector2Array()
var intended := ""
var near := ""
var grid := AStarGrid2D.new()
var area:Rect2
var shade:ColorRect
var prompt:Button
var page
var board
var busy := false

var stage_time := 0.0
var status:Label
var test_run := false
var drag_start := -1.0
signal flipped

func setup(host):
	initialize(host)
	await opening()

func initialize(host):
	game = host
	game.phase = "playing"
	game._started_at = Time.get_datetime_string_from_system(true)
	world = Control.new()
	world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.y_sort_enabled = true
	game._story_stage.add_child(world)
	world.draw.connect(markers)
	shade = ColorRect.new()
	shade.color = Color("23172b55")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(game._story_stage,shade,Rect2(0,0,960,600))
	shade.hide()
	prompt = UI.button(game,Rect2(360,510,240,42),"",interact)
	prompt.hide()
	status = UI.label(game,Rect2(300,12,360,34),"",15,UI.PAPER)
	status.add_theme_stylebox_override("normal",UI.box(Color("273e3bea"),UI.INK,0))
	status.hide()

func opening():
	var curtain = ColorRect.new()
	curtain.color = Color("202338")
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(game._story_stage,curtain,Rect2(0,0,960,600))
	classroom(true)
	sound(0)
	await create_tween().tween_property(curtain,"modulate:a",0.0,.75).finished
	curtain.queue_free()
	var teacher = people[6]
	teacher.pose = "carry"
	await teacher.create_tween().tween_property(teacher,"position",Vector2(480,269),1.9).finished
	teacher.facing = 0
	teacher.pose = "list"
	await line(6,"学校开放日要办文艺演出。谁愿意报名？")
	people[7].pose = "raise"
	await game.pause(.44)
	people[9].pose = "raise"
	await game.pause(1.05)
	question(0)

func sound(index):
	if GameManager.audio_enabled:
		game.sounds.stream = load("res://assessment/audio/team%d.wav"%index)
		game.sounds.volume_db = -9
		game.sounds.play()

func student(role:int,at:Vector2,face:int,zoom:=2.85):
	var kid = game.actor(world,role,at,zoom)
	kid.facing = face
	kid.backpack = false
	people[role] = kid
	if role<2:
		game.hero = kid
		people[0] = kid
	if face!=2 or role in [0,1,7,9]:
		var tag = UI.label(kid,Rect2(0,0,54,21),Cast.NAMES[role],14,UI.PAPER)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.scale = Vector2.ONE/zoom
		tag.position = Vector2(-27/zoom,-30-21/zoom)
		tag.add_theme_stylebox_override("normal",UI.box(UI.TEAL if role<2 else Color("392e3be6"),UI.PAPER,1,6))
	return kid

func furniture(kind:String,at:Vector2,variant:=0):
	var obj := Furniture.new()
	obj.kind = kind
	obj.position = at
	obj.variant = variant
	world.add_child(obj)
	return obj

func reset_room(place:String,bounds:Rect2):
	location = place
	area = bounds
	game._background.texture = load("res://assessment/art/"+("team_" if place in ["studio","classroom","hall"] else "")+place+".png")
	for obj in world.get_children():
		world.remove_child(obj)
		obj.queue_free()
	people.clear()
	obstacles.clear()
	points.clear()
	route.clear()
	intended = ""
	near = ""
	prompt.hide()

func player_role():
	return int(GameManager.assessment_avatar==UI.GIRL)

func classroom(opening:bool):
	reset_room("classroom",Rect2(83,255,802,305))
	var roster = [4,7,8,9,2,5,player_role(),3]
	for i in 8:
		var seat := Vector2([174,354,602,782][i%4],366 if i<4 else 512)
		furniture("desk",seat-Vector2(0,29),i)
		furniture("chair",seat+Vector2(0,4))
		obstacles.append(Rect2(seat-Vector2(73,78),Vector2(146,100)))
		if opening or roster[i]>=2:
			var pupil = student(roster[i],seat,2,2.65)
			pupil.seated = true
	for x in [174,354,602,782]:
		furniture("desk",Vector2(x,628),x)
	var heading = UI.label(world,Rect2(288,115,383,40),"开 放 日   ·   文 艺 演 出",22,Color("fff4cd"))
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	student(6,Vector2(814,264) if opening else Vector2(480,269),-1 if opening else 0,3.25)
	if !opening:
		student(player_role(),Vector2(810,273),-1)
	points["去走廊"] = Vector2(817,264)
	if !opening:
		explore("穿过走廊，去美术教室找漫画组")

func hall(from_class:bool):
	reset_room("hall",Rect2(42,313,877,208))
	student(player_role(),Vector2(108 if from_class else 861,369),1 if from_class else -1)
	points["回教室"] = Vector2(108,321)
	points["看走廊展板"] = Vector2(480,330)
	points["进美术教室"] = Vector2(861,321)
	explore("美术教室在走廊右侧")

func studio():
	reset_room("studio",Rect2(66,277,837,216))
	student(player_role(),Vector2(122,319),1)
	var gathered = game._index>=1
	student(7,Vector2(691,370) if gathered else Vector2(738,308),-1)
	student(8,Vector2(328,288) if gathered else Vector2(225,308),1)
	var peipei = Vector2(305,387) if game._index>=2 else Vector2(354,392)
	student(9,peipei if gathered else Vector2(214,416),1)
	board = furniture("easel",Vector2(528,397),int(gathered))
	studio_task()

func studio_task():
	obstacles.clear()
	obstacles.append(Rect2(428,302,201,109))
	for id in [7,8,9]:
		obstacles.append(Rect2(people[id].position-Vector2(32,32),Vector2(64,53)))
	points.clear()
	points["去走廊"] = Vector2(89,284)
	match game._index:
		0:
			points["听萌萌说"] = Vector2(525,449)
			explore("到画板前，听听漫画组的分工")
		1:
			points["和佩佩看草稿"] = Vector2(405,396)
			explore("走到佩佩身边，看看第一格")
		2:
			points["翻到下一格"] = Vector2(526,448)
			explore("翻开画架上的下一格")
		5:
			explore("离开美术教室")

func approach(id:int,feet:Vector2,face:int):
	var kid = people[id]
	kid.facing = 1 if feet.x>kid.position.x else -1
	kid.pose = "walk"
	var duration = kid.position.distance_to(feet)/123.0
	await kid.create_tween().tween_property(kid,"position",feet,duration).finished
	kid.pose = ""
	kid.facing = face

func gather():
	game.hero.facing = 2
	approach(8,Vector2(328,288),1)
	await game.pause(.2)
	approach(9,Vector2(380,399),1)
	await approach(7,Vector2(691,370),-1)

func sketch():
	var artist = people[7]
	await approach(7,Vector2(620,354),-1)
	artist.z_index = 1
	artist.tip = (board.position+board.pen_tip()-artist.position)/artist.scale.x
	artist.pose = "sketch"
	game.play_sound(1)
	if game.sounds.playing:
		game.sounds.seek(1.2)
	var pencil = create_tween()
	pencil.tween_method(func(fraction):
		board.ink = fraction
		board.queue_redraw()
		artist.tip = (board.position+board.pen_tip()-artist.position)/artist.scale.x
		artist.queue_redraw()
	,0.0,1.0,3.25)
	await pencil.finished
	board.variant = 1
	board.queue_redraw()
	artist.pose = ""
	artist.z_index = 0
	await approach(7,Vector2(691,370),-1)
	await approach(9,Vector2(400,393),1)
	await game.pause(.45)
	await approach(9,Vector2(354,392),1)

func explore(goal:String):
	grid.region = Rect2i(0,0,121,76)
	grid.cell_size = Vector2(8,8)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in 121:
		for y in 76:
			var cell = Vector2i(x,y)
			grid.set_point_solid(cell,!can_walk(Vector2(cell)*8))
	status.text = goal
	status.show()
	game.phase = "explore"
	game.unlock = Time.get_ticks_msec()+160
	busy = false
	near = ""
	route.clear()
	intended = ""
	game.hero.pose = ""
	game.hero.queue_redraw()

func can_walk(p:Vector2):
	if !area.has_point(p):
		return false
	for obstacle in obstacles:
		if obstacle.has_point(p):
			return false
	return true

func markers():
	if game.phase!="explore":
		return
	for key in points:
		var p:Vector2 = points[key]-Vector2(0,16)
		var radius := 6+sin(stage_time*4)*2
		world.draw_circle(p,14,Color("ffbe4788"))
		world.draw_line(p-Vector2(radius,0),p+Vector2(radius,0),Color.WHITE,4)
		world.draw_line(p-Vector2(0,radius),p+Vector2(0,radius),Color.WHITE,4)

func nearest_cell(at:Vector2):
	var cell = Vector2i((at/8).round())
	for r in 17:
		for dx in range(-r,r+1):
			for dy in range(-r,r+1):
				var test = cell+Vector2i(dx,dy)
				if grid.is_in_boundsv(test) and !grid.is_point_solid(test):
					return test
	return Vector2i(-1,-1)

func go(key:String,at:Vector2):
	var first = nearest_cell(game.hero.position)
	var last = nearest_cell(at)
	if first.x<0 or last.x<0:
		return
	intended = key
	route = grid.get_point_path(first,last)

func input(event):
	if game.phase=="flip" and !game._confirm:
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed and Rect2(313,49,355,236).has_point(event.position):
				drag_start = event.position.x
			elif !event.pressed and drag_start>=0:
				if drag_start-event.position.x>50:
					flipped.emit()
				else:
					page.scale.x = .82
				drag_start = -1
		elif event is InputEventMouseMotion and drag_start>=0:
			page.scale.x = clampf(.82-(drag_start-event.position.x)/240,.12,.82)
		elif event is InputEventKey and event.pressed and !event.echo and event.keycode in [KEY_E,KEY_SPACE]:
			flipped.emit()
		return
	if game.phase!="explore" or game._confirm or Time.get_ticks_msec()<game.unlock:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for key in points:
			if event.position.distance_to(points[key]-Vector2(0,25))<65:
				go(key,points[key])
				return
		go("",event.position)
	if event is InputEventKey and event.pressed and !event.echo and event.keycode in [KEY_E,KEY_SPACE]:
		interact()

func _process(delta):
	stage_time += delta
	world.queue_redraw()
	if game.phase!="explore" or game._confirm:
		return
	var dir = Input.get_vector("move_left","move_right","move_up","move_down")
	var kid = game.hero
	var old:Vector2 = kid.position
	if dir!=Vector2.ZERO:
		route.clear()
		intended = ""
		for axis in [Vector2(dir.x,0),Vector2(0,dir.y)]:
			var next = kid.position+axis*WALK_SPEED*minf(delta,.05)
			if can_walk(next):
				kid.position = next
	elif !route.is_empty():
		kid.position = old.move_toward(route[0],WALK_SPEED*delta)
		if kid.position==route[0]:
			route.remove_at(0)
	var motion:Vector2 = kid.position-old
	kid.pose = "walk" if motion!=Vector2.ZERO else ""
	if motion!=Vector2.ZERO:
		kid.facing = (1 if motion.x>0 else -1) if absf(motion.x)>absf(motion.y) else (0 if motion.y>0 else 2)
	near = ""
	for key in points:
		if kid.position.distance_to(points[key])<46:
			near = key
			break
	prompt.visible = near!=""
	prompt.text = near+"   E"
	if route.is_empty() and intended!="" and intended==near:
		interact()

func interact():
	if game.phase=="flip" and !game._confirm:
		flipped.emit()
		return
	if busy or game.phase!="explore" or game._confirm or near=="" or Time.get_ticks_msec()<game.unlock:
		return
	busy = true
	prompt.hide()
	status.hide()
	game.phase = "playing"
	game.hero.pose = ""
	match near:
		"去走廊":
			if game._index==5:
				await finish()
			else:
				hall(location=="classroom")
		"看走廊展板":
			game.hero.facing = 2
			game.say("班级展板","开放日 · 文艺演出      /      学年漫画册 · 美术教室 →")
			await game.pause(2.2)
			game.clear_layer()
			explore("美术教室在走廊右侧")
		"回教室": classroom(false)
		"进美术教室": studio()
		"听萌萌说":
			await gather()
			await line(7,"我画画最拿手了！漫画里的画都让我一个人来画吧。")
			people[8].facing = 0
			people[8].serious = true
			people[8].queue_redraw()
			await line(-1,"安安也很喜欢画画。她的脸色严肃起来。")
			question(1)
		"和佩佩看草稿":
			game.hero.facing = -1
			await show_page(0)
			people[9].serious = true
			people[9].queue_redraw()
			var tug = page.create_tween().set_loops(3)
			tug.tween_property(page,"rotation",-.035,.1)
			tug.tween_property(page,"rotation",.035,.1)
			await line(9,"萌萌把我的鼻子画得这么大！气死我了，我想把它撕了！")
			question(2)
		"翻到下一格":
			game.hero.facing = 2
			page = furniture("page",Vector2(508,159),0)
			page.scale = Vector2.ONE*.82
			page.z_index = 4
			game.phase = "flip"
			drag_start = -1
			prompt.text = "向左拖动画纸   /   E 翻页"
			prompt.show()
			await flipped
			prompt.hide()
			game.phase = "playing"
			await page.create_tween().tween_property(page,"scale:x",.02,.18).finished
			page.queue_free()
			await show_page(1+player_role())
			sound(1)
			for id in [7,8,9]:
				var kid = people[id]
				var jump = kid.create_tween().set_loops(3)
				jump.tween_property(kid,"position:y",kid.position.y-5,.13)
				jump.tween_property(kid,"position:y",kid.position.y,.13)
			await line(-1,"萌萌给你画了一对大象耳朵，全班都笑了起来。")
			question(3)


func line(id:int,words:String):
	var actor = people.get(id)
	var nameplate = Cast.NAMES[id] if id>=0 else "美术教室"
	if id==-2:
		nameplate = "心里想"
	if actor and actor.pose=="":
		actor.pose = "talk"
	game.say(nameplate,words)
	if id<0 and location=="classroom":
		game.layer.get_child(0).position.y = 52
	await game.pause(clampf(words.length()*.115+.65,1.6,4.5))
	game.clear_layer()
	if actor and actor.pose=="talk":
		actor.pose = ""

func show_page(style:int):
	game.play_sound(1)
	page = furniture("page",Vector2(508,159),style)
	page.z_index = 4
	page.scale = Vector2(.03,.82)
	await page.create_tween().tween_property(page,"scale:x",.82,.34).finished
	await game.pause(1.15)

func question(index:int):
	game._index = index
	game._show_item()
	game._speaker.text = ["报名","安安","回应佩佩","我的感受","心里想","回应萌萌"][index]

func respond(choice:int):
	game.phase = "playing"
	game.panel.hide()
	game._toggle.hide()
	shade.hide()

	game._next.hide()
	game._progress.hide()
	var words:String = game._items[game._index].options[choice]
	match game._index:
		0:
			if choice in [1,4]:
				game.hero.pose = "raise"
				await line(-2,words)
				await reply_to(6,choice)
			elif choice==2:
				game.hero.pose = "raise"
				await line(0,"需要帮手的话，我可以来。")
				await reply_to(6,choice)
			else:
				await line(-2,words)
			for pupil in [game.hero,people[7],people[9]]:
				pupil.pose = ""
			await line(6,"这学年还有件事。我们一起画本漫画册，把这一年的经历记下来。")
			await line(6,"下课后，漫画组到走廊另一头的美术教室集合。")
			sound(0)
			game.hero.seated = false
			game.hero.facing = -1
			await move_to(Vector2(493,512),.48)
			people[6].pose = ""
			people[6].facing = -1
			people[6].pose = "carry"
			await people[6].create_tween().tween_property(people[6],"position:x",374,.48).finished
			people[6].facing = 0
			people[6].pose = "list"
			explore("走到右上方教室门口   ·   方向键 / 点击地面")
		1:
			await line(-2,words)
			people[8].facing = 1
			people[8].serious = false
			people[8].queue_redraw()
			await line(7,"我先把第一格画出来。")
			await sketch()
			studio_task()
		2:
			await line(0,words.trim_prefix("“").trim_suffix("”") if choice!=3 else "这鼻子能不能闻到明天食堂吃什么呀？")
			await reply_to(9,choice)
			people[9].serious = false
			people[9].queue_redraw()
			page.queue_free()
			await approach(9,Vector2(305,387),1)
			studio_task()
		3:
			await line(-2,words)
			await line(-1,"大家还在拿你的耳朵开玩笑。你开始感到不舒服……")
			question(4)
		4:
			await line(-2,words)
			question(5)
		5:
			await ending(choice)

func move_to(point:Vector2,duration:float):
	game.hero.pose = "walk"
	await game.hero.create_tween().tween_property(game.hero,"position",point,duration).finished
	game.hero.pose = ""

func ending(choice:int):
	game.hero.facing = 1
	match choice:
		0:
			await line(0,"我的耳朵才不是那样的！")
			await reply_to(7,choice)
		1:
			game.hero.pose = "breathe"
			await game.pause(1.7)
			await move_to(Vector2(666,436),.68)
			game.hero.facing = 2
			await line(0,"萌萌，刚才这样画我，我觉得不舒服。")
			await reply_to(7,choice)
		2:
			await line(0,"我觉得不舒服，能把耳朵擦掉吗？")
			await reply_to(7,choice)
		3:
			game.hero.facing = -1
			await line(-2,game._items[5].options[choice])
		4:
			await line(0,"你太讨厌了！谁让你这么画我的！")
			sound(2)
			var half = page.duplicate()
			world.add_child(half)
			half.variant = page.variant
			page.half = -1
			half.half = 1
			page.queue_redraw()
			half.queue_redraw()
			for piece in [page,half]:
				var tear = piece.create_tween().set_parallel()
				tear.tween_property(piece,"position",piece.position+Vector2(piece.half*70,118),.55)
				tear.tween_property(piece,"rotation",piece.half*.3,.55)
			await game.pause(1.15)
			half.queue_free()
			await reply_to(7,choice)
	page.queue_free()
	board.visible = choice!=4
	studio_task()

func finish():
	hall(false)
	status.hide()
	game.phase = "playing"
	game.hero.facing = -1
	await move_to(Vector2(555,372),1.5)
	await game.pause(.65)
	shade.color = Color("251d31",0)
	shade.show()
	await create_tween().tween_property(shade,"color:a",1.0,.65).finished
	game._stamp += 1
	game._finish_story()

func reply_to(role:int,choice:int):
	while game._prompt.text=="……" and !game._busy:
		await game.pause(.1)
	await game.invite(role,game._prompt.text if game._prompt.text!="……" else game.memory.BEATS[game._items[game._index].id][choice+2][1])

func album(card):
	UI.keepsake(card,1)
