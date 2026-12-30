extends "res://assessment/scripts/TeamStory.gd"

const Prop = preload("res://assessment/scripts/FestivalProp.gd")
const STEPS = ["侧步","拍翅","鞠躬"]
var joining := true
var dressed := 0
var practice := 0
var lights
var sketch_card
var parts := {}
var form
var live := false

func prop(kind:String,at:Vector2,zoom:=1.0):
	var item = Prop.new()
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.kind = kind
	item.active = true
	item.position = at
	item.scale = Vector2.ONE*zoom
	world.add_child(item)
	return item

func setup(host):
	initialize(host)
	corridor(false)
	await line(-2,"放学了。我们约好今天碰面，商量艺术节的装扮。")
	task("去看看艺术节通知",{"读展板":Vector2(471,312)})

func task(goal:String,targets:Dictionary):
	points = targets
	explore(goal)

func corridor(end:bool):
	reset_room("hall",Rect2(48,274,867,204))
	student(player_role(),Vector2(803 if end else 109,391),-1 if end else 1,3.2)
	if end:
		lights.queue_free()
		game._background.modulate = Color("ffccab")
		student(13,Vector2(439,350),1,3.25).pose = "list"
		obstacles.append(Rect2(405,320,73,58))
		task("散场后  ·  小满手里还有一张表",{"找小满":Vector2(518,350)})

func workshop():
	reset_room("studio",Rect2(87,284,787,208))
	game._background.modulate = Color.WHITE
	student(player_role(),Vector2(122,368),1,3.25)
	student(13,Vector2(507,325),-1,3.3)
	student(14,Vector2(621,363),-1,3.35)
	student(5,Vector2(314,316),1,3.15)
	sketch_card = prop("idea",Vector2(218,457),.74)
	obstacles.append_array([Rect2(185,407,69,53),Rect2(270,291,80,48),Rect2(463,299,84,47),Rect2(581,338,78,48)])
	task("美术室  ·  和小组碰面",{"听小满的提议":Vector2(427,363)})

func fitting():
	reset_room("studio",Rect2(89,289,788,206))
	student(player_role(),Vector2(434,424),1,3.3)
	student(13,Vector2(528,335),-1,3.3).costume = true
	student(14,Vector2(378,333),1,3.3).costume = joining
	student(5,Vector2(814,356),-1,3.2).costume = true
	prop("rack",Vector2(228,365))
	prop("caps",Vector2(683,345))
	obstacles.append_array([Rect2(142,280,168,94),Rect2(608,279,144,77),Rect2(335,304,230,56),Rect2(778,319,80,53)])
	lift_labels()
	fit_task()

func fit_task():
	var targets = {}
	if !(dressed & 1):
		targets["取羽衣"] = Vector2(236,401)
	if !(dressed & 2):
		targets["取鸡冠帽"] = Vector2(683,391)
	if dressed==3:
		task("换装完成  ·  从左门去礼堂",{"去排练":Vector2(109,304)})
	else:
		task("试穿  ·  自选顺序，羽衣和鸡冠帽" if joining else "帮小杰试装  ·  领取两件配饰",targets)

func lift_labels():
	for id in [0,13,14,5]:
		var kid = people[id]
		kid.get_child(0).position.y -= 6

func stage():
	reset_room("festival",Rect2(95,309,775,156))
	lights = prop("lights",Vector2.ZERO)
	lights.reparent(game._story_stage,false)
	game._story_stage.move_child(lights,0)
	game._background.modulate = Color("e5e5fa")
	student(player_role(),Vector2(142,414),1,3.35).costume = joining
	for i in 3:
		var at = Vector2(345+163*i,340)
		student([13,14,5][i],at,-1,3.35).costume = true
		obstacles.append(Rect2(at-Vector2(35,24),Vector2(70,46)))
	lift_labels()
	task("礼堂彩排  ·  走近小满",{"开始排练":Vector2(264,366)})

func dance(kid,step:int):
	kid.facing = 0
	match step:
		0:
			kid.pose = "walk"
			var side = kid.create_tween()
			side.tween_property(kid,"position:x",kid.position.x+32,.32)
			side.tween_property(kid,"position:x",kid.position.x,.32)
			await side.finished
		1:
			kid.pose = "flap"
			await game.pause(.83)
		2:
			kid.facing = 1
			var bow = kid.create_tween()
			bow.tween_property(kid,"rotation",.37,.32)
			bow.tween_property(kid,"rotation",0.0,.39)
			await bow.finished
			kid.facing = 0
	kid.pose = ""

func instruction():
	game.clear_layer()
	game.phase = "practice"
	status.text = ("跟着做" if joining else "给队友发提示")+"  ·  "+STEPS[practice]+"   %d / 3"%(practice+1)
	status.show()
	for i in 3:
		UI.button(game.layer,Rect2(211+184*i,504,164,46),"%d   %s"%[i+1,STEPS[i]],imitate.bind(i))

func input(event):
	if game.phase=="practice":
		if event is InputEventKey and event.pressed and !event.echo and event.keycode in [KEY_1,KEY_2,KEY_3]:
			imitate(event.keycode-KEY_1)
		return
	super(event)

func imitate(step:int):
	if game.phase!="practice" or game._confirm:
		return
	game.phase = "playing"
	game.clear_layer()
	if step!=practice:
		status.text = "再看小满示范一次  ·  "+STEPS[practice]
		await dance(people[13],practice)
		instruction()
		return
	status.hide()
	if !joining:
		game.hero.pose = "wave"
	await dance(game.hero if joining else people[14],step)
	game.hero.pose = ""
	practice += 1
	if practice<3:
		await dance(people[13],practice)
		instruction()
	else:
		await line(13,"好啦，正式上场就按这个顺序！")
		task("彩排结束  ·  到左侧幕布候场",{"到侧幕":Vector2(119,361)})

func perform():
	shade.show()
	await create_tween().tween_property(shade,"color:a",1.0,.45).finished
	game._background.modulate = Color("ffdfba")
	obstacles.clear()
	var group = [13,14,5]
	if joining:
		group.insert(1,0)
	else:
		game.hero.position = Vector2(113,429)
		game.hero.facing = 1
		sketch_card = prop("caps",Vector2(190,445),.7)
	for i in group.size():
		var kid = people[group[i]]
		kid.position = Vector2(99 if i<2 else 852,316+83*(i%2))
		kid.facing = 1 if i<2 else -1
	await create_tween().tween_property(shade,"color:a",0.0,.55).finished
	shade.hide()
	game.play_sound(3)
	status.text = "校园艺术节  ·  小鸡出场"
	status.show()
	var entrance = create_tween().set_parallel()
	for i in group.size():
		var kid = people[group[i]]
		kid.pose = "walk"
		var x = 480+(i-(group.size()-1)*.5)*152
		entrance.tween_property(kid,"position",Vector2(x,404+10*(i%2)),1.55).set_delay(i*.12)
	await entrance.finished
	for id in group:
		people[id].pose = ""
		people[id].facing = 0
	status.hide()
	for step in 3:
		if !joining:
			game.hero.pose = "wave"
		for id in group:
			dance(people[id],step)
		await game.pause(1.08)
	game.hero.pose = ""
	lights.live = true
	live = true
	if GameManager.audio_enabled:
		game.sounds.stream = preload("res://assessment/audio/applause.wav")
		game.sounds.volume_db = -5
		game.sounds.play()
	await game.pause(1.8)
	question(3)

func stumble():
	lights.live = false
	var jay = people[14]
	jay.facing = 1
	jay.pose = "walk"
	await jay.create_tween().tween_property(jay,"position:x",jay.position.x+28,.45).finished
	jay.broken = true
	jay.queue_redraw()
	for key in ["crest","tail"]:
		var crown = key=="crest"
		var piece = prop(key,jay.position+Vector2(0,-94 if crown else -35))
		parts[key] = piece
		var fall = piece.create_tween().set_parallel()
		fall.tween_property(piece,"position",jay.position+Vector2(62 if crown else -62,30),.74).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		fall.tween_property(piece,"rotation",.46 if crown else -.42,.64)
	var slip = jay.create_tween().set_loops(2)
	slip.tween_property(jay,"rotation",.17,.25)
	slip.tween_property(jay,"rotation",0.0,.25)
	await slip.finished
	jay.pose = ""
	jay.facing = -1
	for id in [13,5,0]:
		people[id].facing = 1 if people[id].position.x<jay.position.x else -1
	await game.pause(.8)
	question(4)

func repair_task():
	var targets = {}
	for key in parts:
		targets["捡鸡冠" if key=="crest" else "捡尾羽"] = parts[key].position+Vector2(0,9)
	task("帮小杰重新系好配件",targets)

func interact():
	if busy or game.phase!="explore" or game._confirm or near=="" or Time.get_ticks_msec()<game.unlock:
		return
	busy = true
	prompt.hide()
	status.hide()
	game.phase = "playing"
	game.hero.pose = ""
	match near:
		"读展板":
			game.hero.facing = 2
			game.say("校园艺术节","小组主题装扮展示  ·  放学后分组商量服装，地点在美术室。")
			await game.pause(3)
			game.clear_layer()
			task("到走廊右边的美术室",{"进美术室":Vector2(849,303)})
		"进美术室": workshop()
		"听小满的提议":
			game.hero.facing = 1
			page = prop("chick",Vector2(510,176),1.35)
			await line(13,"我们一人戴一顶鸡冠帽，扮成一群小鸡怎么样？")
			await line(-2,"我一点也不喜欢这个主意。")
			question(0)
		"拿起我的草图":
			sketch_card.queue_free()
			game.hero.facing = 1
			await move_to(Vector2(408,391),.86)
			page = prop("idea",Vector2(404,205),1.45)
			game.hero.pose = "wave"
			await line(0,"我想到了！扮成我最喜欢的动画里的角色吧！")
			game.hero.pose = ""
			people[13].facing = 1
			people[14].pose = "list"
			await game.pause(1.65)
			page.queue_free()
			question(1)
		"看定稿":
			await line(13,"那我们组就定小鸡啦。")
			await line(-2,"我还是很不喜欢这套装扮。")
			question(2)
		"取羽衣","取鸡冠帽":
			dressed |= 1 if near=="取羽衣" else 2
			var model = game.hero if joining else people[14]
			if !joining:
				game.hero.facing = 1 if game.hero.position.x<378 else -1
				await move_to(Vector2(377,419),.83)
				game.hero.facing = 2
			model.facing = 0
			model.outfit = dressed
			model.pose = "flap"
			game.play_sound(1)
			await game.pause(.85)
			model.pose = ""
			fit_task()
		"去排练": stage()
		"开始排练":
			await line(13,"先看我做一遍，再跟着来。侧步、拍翅、鞠躬！")
			await dance(people[13],0)
			instruction()
		"到侧幕": await perform()
		"问问小杰":
			game.hero.facing = 1
			await move_to(people[14].position-Vector2(78,0),.24)
			await line(14,"又掉了！我一走就往下滑，脚都迈不开了。")
			question(5)
		"捡鸡冠","捡尾羽":
			var key = "crest" if near=="捡鸡冠" else "tail"
			var obj = parts[key]
			obj.z_index = 3
			await obj.create_tween().tween_property(obj,"position",people[14].position+Vector2(0,-93 if key=="crest" else -27),.48).finished
			parts.erase(key)
			if !parts.is_empty():
				form = obj
				repair_task()
			else:
				form.queue_free()
				obj.queue_free()
				people[14].broken = false
				people[14].queue_redraw()
				game.hero.facing = 1 if game.hero.position.x<people[14].position.x else -1
				people[14].facing = -game.hero.facing
				await finish_reply(1)
		"离开舞台":
			game.hero.facing = 1
			await move_to(Vector2(897,405),.45)
			corridor(true)
		"找小满":
			game.hero.facing = -1
			await line(13,"开放日还有文艺演出，你会报名吗？")
			question(6)
		"收下小鸡徽章":
			await game.pause(.35)
			game._stamp += 1
			game._finish_story()

func question(index:int):
	game._index = index
	game._show_item()
	game._speaker.text = ["回应小满","心里想","我的反应","此刻的感受","小杰的感受","回应小杰","开放日"][index]

func respond(choice:int):
	game.phase = "playing"
	game.panel.hide()
	game._toggle.hide()
	game._next.hide()
	game._progress.hide()
	var words = game._items[game._index].options[choice]
	match game._index:
		0:
			if choice==2:
				await game.pause(1.4)
			else:
				await line(0,["我不太喜欢这个主意，能扮成别的吗？","这个主意太糟糕了！","","我不喜欢。","这身装扮也太怪了吧！"][choice])
			await reply_to(13,choice)
			page.queue_free()
			task("把自己的想法画给大家看",{"拿起我的草图":Vector2(270,433)})
		1:
			await line(-2,words)
			people[14].pose = ""
			task("到小杰身边看定稿",{"看定稿":Vector2(554,387)})
		2:
			joining = choice!=4
			await line(-2,words)
			if !joining:
				await line(13,"侧幕还需要人给动作提示。")
			fitting()
		3:
			await line(-2,words)
			await stumble()
		4:
			await line(-2,words)
			for id in [13,14,5]:
				obstacles.append(Rect2(people[id].position-Vector2(32,24),Vector2(64,43)))
			task("走到小杰身边",{"问问小杰":people[14].position-Vector2(78,0)})
		5:
			match choice:
				0: await line(0,"没关系，先别急。")
				1:
					repair_task()
					return
				2: await game.pause(1.3)
				3:
					var laugh = create_tween().set_loops(2)
					laugh.tween_property(game.hero,"position:y",game.hero.position.y-6,.16)
					laugh.tween_property(game.hero,"position:y",game.hero.position.y,.16)
					await line(0,"哈哈哈！")
				4:
					if !joining:
						game.hero.facing = -1
						await move_to(Vector2(248,449),.9)
						sketch_card.queue_free()
						prop("crest",Vector2(185,438))
						game.hero.facing = 1
						await move_to(people[14].position-Vector2(86,-25),.95)
					game.hero.broken = true
					game.hero.queue_redraw()
					var loose = prop("tail",game.hero.position-Vector2(22,43))
					await loose.create_tween().tween_property(loose,"position:y",game.hero.position.y+10,.5).finished
					await line(0,"你看，我这件也散啦！")
			await finish_reply(choice)
		6:
			await line(0,["我也许能演得不错，我报名！","要是需要帮忙，我可以来。","我肯定演不好，就不报了。","我报名！一定很好玩。","参加演出我会很不好意思。"][choice])
			people[13].pose = ""
			if choice in [0,3]:
				var signup = prop("signed",Vector2(483,191),1.5)
				game.play_sound(1)
				await game.pause(1.2)
				signup.queue_free()
			await line(13,["那我把表交给老师啦。","好，我记下啦，需要帮忙就叫你。","嗯，那我先把表收起来。","那下次排练见！","嗯，不着急。"][choice])
			prop("medal",Vector2(658,343),.8)
			task("散场  ·  取走小组的纪念徽章",{"收下小鸡徽章":Vector2(646,401)})

func finish_reply(choice:int):
	await reply_to(14,choice)
	task("谢幕  ·  从右侧下台",{"离开舞台":Vector2(824,413)})

func album(card):
	UI.keepsake(card,3)
