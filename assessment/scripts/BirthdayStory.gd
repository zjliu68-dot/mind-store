extends "res://assessment/scripts/TeamStory.gd"

const Prop = preload("res://assessment/scripts/BirthdayProp.gd")
const TABLE = Vector2(480,404)
const LEFT = TABLE+Vector2(-156,-26)
const RIGHT = TABLE+Vector2(156,-26)
const SIT_POINT = LEFT+Vector2(-85,-6)
var floor_extension:TextureRect
var table
var garland
var recipe := 0
var fruit := 0
var icing := 0
var flames := 0
var plates := 0
var choices := []
var skip:Button
var closeup
var finished := false

func prop(kind:String,at:Vector2):
	var item = Prop.new()
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.kind = kind
	item.active = true
	item.position = at
	world.add_child(item)
	return item

func task(goal:String,targets:Dictionary):
	points = targets
	explore(goal)

func setup(host):
	initialize(host)
	# Reserve relative levels 0..4 for the room, including the moving cake slice.
	# Menus, dialogue and confirmation panels remain at canvas level 0.
	game._background.z_index = -6
	game._story_stage.z_index = -5
	dining(false)
	await line(-2,"下周就是我的生日了。有一样东西，我真的很想要。")
	task("晚饭前  ·  去餐柜拿愿望卡",{"拿愿望卡":Vector2(240,278)})

func dining(party:bool):
	reset_room("dining",Rect2(67,268,825,257))
	game._background.modulate = Color.WHITE
	prop("rug",TABLE-Vector2(0,456))
	prop("seat",LEFT-Vector2(0,1))
	var right_seat = prop("seat",RIGHT-Vector2(0,1))
	right_seat.side = -1
	table = prop("dinner",TABLE)
	table.party = party
	student(12,TABLE-Vector2(0,76),0,3.95).seated = true
	student(11,RIGHT,-1,3.14).seated = true
	student(player_role(),Vector2(139,380),1,3.53)
	obstacles.append_array([Rect2(TABLE-Vector2(206,142),Vector2(414,152))])
	if party:
		garland = prop("garland",Vector2.ZERO)
		task("一周后  ·  生日快乐！先点亮窗边彩灯",{"打开彩灯":Vector2(199,283)})
	else:
		page = prop("card",Vector2(241,217))
		page.scale = Vector2.ONE*.38

func sit():
	game.hero.z_index = 1
	game.hero.facing = 1
	await move_to(LEFT-Vector2(13,3),.35)
	game.hero.seated = true
	game.hero.queue_redraw()
	await game.hero.create_tween().tween_property(game.hero,"position",LEFT,.18).finished
	game.hero.z_index = 0

func stand():
	game.hero.z_index = 1
	game.hero.position = LEFT-Vector2(9,4)
	game.hero.seated = false
	game.hero.facing = -1
	game.hero.queue_redraw()
	await move_to(LEFT+Vector2(-98,16),.63)
	game.hero.z_index = 0

func school():
	floor_extension.queue_free()
	reset_room("hall",Rect2(55,263,848,210))
	var hero = student(player_role(),Vector2(826,383),-1,3.2)
	hero.backpack = true
	hero.serious = true
	game._background.modulate = Color("eaf5ff")
	task("第二天早上  ·  去左边的教室",{"进教室":Vector2(110,301)})

func friends():
	reset_room("classroom",Rect2(77,265,815,276))
	for x in [131,305,653,827]:
		for y in [462,595]:
			furniture("desk",Vector2(x,y-34),x)
			furniture("chair",Vector2(x,y+2))
			obstacles.append(Rect2(x-72,y-91,144,116))
	student(4,Vector2(364,324),1,3.1)
	student(5,Vector2(505,306),-1,3.16)
	student(15,Vector2(678,325),-1,3.09)
	var hero = student(player_role(),Vector2(820,296),-1,3.13)
	hero.serious = true
	hero.backpack = true
	for id in [4,5,15]:
		obstacles.append(Rect2(people[id].position-Vector2(31,20),Vector2(62,45)))
	task("上课前  ·  小雨在课桌旁",{"找小雨":Vector2(425,364)})

func outside():
	reset_room("fork",Rect2(71,338,831,130))
	var hero = student(player_role(),Vector2(119,414),1,3.38)
	hero.backpack = true
	game._background.modulate = Color("ffe5be")
	task("离校路上  ·  走到路牌旁",{"看看路口":Vector2(556,388)})

func interact():
	if busy or game.phase!="explore" or game._confirm or near=="" or Time.get_ticks_msec()<game.unlock:
		return
	busy = true
	prompt.hide()
	status.hide()
	game.phase = "playing"
	game.hero.pose = ""
	match near:
		"拿愿望卡":
			game.hero.facing = 2
			game.play_sound(1)
			page.queue_free()
			await game.pause(.42)
			task("晚饭上桌了  ·  到左边的椅子坐下",{"坐下吃饭":SIT_POINT})
		"坐下吃饭":
			await sit()
			people[11].pose = "supper"
			await line(0,"下周我就过生日啦！我想说说我最想收到的那件礼物。")
			game.hero.pose = "map"
			await game.pause(.82)
			game.hero.pose = ""
			await line(-2,"我把自己想要的礼物告诉了大家。")
			people[11].pose = ""
			people[11].serious = true
			await line(11,"你是家里最不讨人喜欢的，净给家里丢脸！你什么礼物都不配拿！")
			await game.pause(.86)
			question(0)
		"离开餐厅": school()
		"进教室": friends()
		"找小雨":
			game.hero.facing = -1
			await line(4,"你今天怎么气呼呼的？")
			await line(0,"昨晚我说了想要的生日礼物，弟弟却说我什么都不配拿。")
			await line(0,"家里打算送我裤子和外套。可我想要的不是这些。")
			await line(4,"你真是个傻瓜，脸皮可真厚！")
			await line(4,"我想要什么就自己存钱买，哪能什么都指望别人送？")
			question(3)
		"走出教室": outside()
		"看看路口":
			game.hero.facing = 2
			await line(-2,"我们快搬到另一个城市了。到时候要去新的学校，认识新的朋友……")
			question(6)
		"打开彩灯":
			game.hero.facing = 2
			garland.lights = true
			await game.pause(.62)
			await line(11,"灯亮啦！蛋糕还等你来装饰呢！")
			task("到自己的座位，准备过生日",{"坐到蛋糕旁":SIT_POINT})
		"坐到蛋糕旁":
			await sit()
			await line(12,"今天你来当小小蛋糕师。")
			skip.hide()
			menu()

# Keep the full table above the taller three-row choice panel.
func frame_dinner(offset:float):
	if !floor_extension:
		floor_extension = TextureRect.new()
		floor_extension.texture = game._background.texture
		floor_extension.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		floor_extension.stretch_mode = game._background.stretch_mode
		floor_extension.flip_v = true
		floor_extension.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(game._background,floor_extension,Rect2(0,600,960,600))
	var pan = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	pan.tween_property(world,"position:y",offset,.2)
	pan.tween_property(game._background,"position:y",offset,.2)

func question(index:int):
	if index<3:
		frame_dinner(-74)
	game._index = index
	game._show_item()
	game._speaker.text = ["心里想","回应弟弟","回应妈妈","我的感受","小雨的感受","我的行动","新的学校"][index]

func respond(choice:int):
	game.phase = "playing"
	game.panel.hide()
	game._toggle.hide()
	game._next.hide()
	game._progress.hide()
	if game._index<3:
		frame_dinner(0)
	var words = game._items[game._index].options[choice]
	match game._index:
		0:
			await line(-2,words)
			question(1)
		1:
			match choice:
				0:
					game.hero.serious = true
					await line(0,"你凭什么这么说我？你才讨厌！")
				1:
					game.hero.pose = "supper"
					await game.pause(1.65)
					game.hero.pose = ""
				2: await line(-2,"算了，不把这话看得那么重。")
				3:
					var dots = prop("count",Vector2(480,143))
					for i in 10:
						dots.count = i+1
						await game.pause(.34)
					dots.queue_free()
					await line(0,"我想说说这件事。")
				4: await line(0,"换个话题吧，今天学校有什么新鲜事？")
			await line(12,"你又长高了，现在正需要一条裤子和一件外套。")
			var clothes = prop("coat",Vector2(480,170))
			await line(12,"我们打算把这两件衣服送给你当生日礼物。")
			clothes.queue_free()
			question(2)
		2:
			if choice==2:
				await stand()
				await move_to(Vector2(131,388),.55)
			elif choice==3:
				game.hero.serious = true
				game.hero.queue_redraw()
				await game.pause(1.2)
			else:
				await line(0,["这不是我想要的礼物。","这不公平！","","","我不同意，我宁愿你们直接给我钱。"][choice])
			await reply_to(12,choice)
			if game.hero.seated:
				await stand()
			task("晚饭结束  ·  从左边回房间",{"离开餐厅":Vector2(92,384)})
		3:
			await line(-2,words)
			await line(5,"小雨，要是你过生日家里人不送你喜欢的东西，他们就是小气鬼！")
			people[4].facing = -1
			await game.pause(1.6)
			question(4)
		4:
			await line(-2,words)
			await approach(15,Vector2(589,338),-1)
			people[5].facing = 1
			people[15].serious = true
			await line(15,"浩浩，你这么说真讨厌！你家里人才小气呢！")
			people[5].pose = "talk"
			await game.pause(.55)
			people[5].pose = ""
			question(5)
		5:
			game.hero.facing = 1
			obstacles.append(Rect2(555,314,68,53))
			if choice==3:
				await move_to(Vector2(454,273),.46)
				await move_to(Vector2(819,273),1.48)
				outside()
				return
			await line(0,["先别吵了，大家都缓一缓。","你们说的都有道理，每家的情况都不一样。","我也要说，凭什么这么说别人家里人？","","对了，下一节是什么课？"][choice])
			people[5].facing = -1
			await line(5,["那我先不说了。","嗯，我只知道我家的情况。","我刚才说的是礼物的事！","","我看看课表。"][choice])
			task("放学了  ·  走到右边的门口",{"走出教室":Vector2(823,285)})
		6:
			await line(-2,words)
			shade.show()
			await create_tween().tween_property(shade,"color:a",1.0,.65).finished
			dining(true)
			game.phase = "playing"
			await create_tween().tween_property(shade,"color:a",0.0,.65).finished
			shade.hide()
			game.phase = "explore"
			skip = UI.button(game,Rect2(757,554,186,38),"跳过庆生，收好卡片",finish,true)

func card_style():
	return fruit+3*icing

func menu():
	game.clear_layer()
	game.phase = "birthday"
	status.show()
	status.text = ["选一种水果","挑选奶油口味","依次点亮三支蜡烛","闭上眼睛，许个愿","把蛋糕分给大家"][recipe]+"   ·   点击或按数字键"
	choices = []
	if recipe<4:
		var card = UI.panel(game.layer,Rect2(267,118,426,307))
		closeup = Prop.new()
		closeup.kind = "cake"
		closeup.position = Vector2(card.size.x/2,269)
		closeup.scale = Vector2.ONE*2.04
		closeup.fruit = fruit
		closeup.icing = icing
		closeup.candles = flames
		closeup.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(closeup)
	var names = [["草莓","蓝莓","蜜橘"],["香草","草莓","巧克力"],["左边","中间","右边"],["吹灭蜡烛"],["自己","弟弟","妈妈"]][recipe]
	for i in names.size():
		var disabled = (recipe==2 and flames & (1<<i)) or (recipe==4 and plates & (1<<i))
		var x = 480+(i-(names.size()-1)*.5)*173
		var b = UI.button(game.layer,Rect2(x-77,515,154,44),"%d  %s"%[i+1,names[i]],pick.bind(i))
		b.disabled = disabled
		choices.append(b)
		if recipe==2 and !disabled:
			var target = Button.new()
			target.flat = true
			target.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			target.pressed.connect(pick.bind(i))
			UI.place(closeup.get_parent(),target,Rect2(closeup.position.x+(i-1)*61-27,33,54,110))
	skip.show()

func input(event):
	if game.phase=="birthday":
		if event is InputEventKey and event.pressed and !event.echo and !game._confirm and event.keycode in [KEY_1,KEY_2,KEY_3]:
			pick(event.keycode-KEY_1)
		return
	super(event)

func pick(i:int):
	if game.phase!="birthday" or game._confirm or i<0 or i>=choices.size() or choices[i].disabled:
		return
	game.phase = "playing"
	skip.hide()
	match recipe:
		0:
			fruit = i
			table.fruit = i
			recipe = 1
		1:
			icing = i
			table.icing = i
			recipe = 2
		2:
			flames |= 1<<i
			table.candles = flames
			if flames==7:
				recipe = 3
		3:
			status.hide()
			for k in [2,1,0]:
				flames &= ~(1<<k)
				closeup.smoke[k] = closeup.t
				closeup.candles = flames
				table.candles = flames
				await game.pause(.19)
			await game.pause(.64)
			table.cut = true
			game.clear_layer()
			game.play_sound(4)
			people[11].pose = "wave"
			await line(12,"生日快乐！来，切蛋糕啦。")
			people[11].pose = ""
			recipe = 4
		4:
			plates |= 1<<i
			var slice = prop("slice",TABLE-Vector2(0,78))
			slice.z_index = 4
			slice.fruit = fruit
			slice.icing = icing
			var give = slice.create_tween()
			give.tween_property(slice,"position",TABLE-Vector2(0,117),.2)
			give.tween_property(slice,"position",TABLE+[Vector2(-83,-81),Vector2(83,-81),Vector2(0,-106)][i],.35)
			await give.finished
			slice.queue_free()
			table.served = plates
			var guest = [0,11,12][i]
			people[guest].pose = "talk"
			await game.pause(.45)
			people[guest].pose = ""
			if plates==7:
				game.clear_layer()
				status.hide()
				await line(11,"我这块上面还有一颗"+["草莓","蓝莓","蜜橘"][fruit]+"！")
				await line(-2,"把今晚的烛光也画在愿望卡上吧。")
				finish()
				return
	menu()

func finish():
	if game._confirm or finished or (skip.visible and game.phase not in ["birthday","explore"]):
		return
	finished = true
	skip.hide()
	prompt.hide()
	status.hide()
	game.clear_layer()
	game.phase = "playing"
	game._stamp += 1
	game._finish_story()

func album(card):
	UI.keepsake(card,4,card_style())
