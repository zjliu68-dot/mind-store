extends "res://assessment/scripts/TeamStory.gd"

const Prop = preload("res://assessment/scripts/MovingProp.gd")
var packing
var picture
var carrying := false
var photographed := false
var clothes

func setup(host):
	initialize(host)
	bedroom()
	shade.color = Color("344161")
	shade.show()
	await create_tween().tween_property(shade,"color:a",0.0,1.1).finished
	shade.hide()
	await line(-2,"今天就要搬走了。书包还没收好呢。")
	tasks()

func object_at(kind:String,at:Vector2,zoom:float):
	var obj = Prop.new()
	obj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj.kind = kind
	obj.position = at
	obj.scale = Vector2.ONE*zoom
	obj.active = true
	world.add_child(obj)
	return obj

func bedroom():
	reset_room("move",Rect2(75,326,818,105))
	student(player_role(),Vector2(375 if game._index<0 else 803,377),-1,3.25)
	obstacles.append(Rect2(0,280,185,83))
	picture = object_at("painting",Vector2(287,316),.86)
	if game._index<0:
		packing = object_at("box",Vector2(591,310),.82)
		packing.active = false

func living(from_car:bool):
	reset_room("landing",Rect2(54,286,858,217))
	student(player_role(),Vector2(854 if from_car else 106,398),-1 if from_car else 1,3.25)
	object_at("box",Vector2(78,575),1.24)
	object_at("box",Vector2(79,496),.87)
	object_at("box",Vector2(187,552),.79)
	object_at("box",Vector2(898,538),.93)
	clothes = object_at("coat",Vector2(715,531),.88)
	obstacles.append_array([Rect2(45,430,99,90),Rect2(665,475,249,64)])
	packing = object_at("box",Vector2(803,560),1.02)
	packing.active = false
	if game._index<2:
		student(10,Vector2(405,332),-1,3.45)
		student(11,Vector2(721,371),-1,2.6)
		obstacles.append_array([Rect2(367,306,76,51),Rect2(683,343,76,56)])
	elif from_car:
		student(12,Vector2(587,401),1,3.8)
		obstacles.append(Rect2(555,373,66,49))
		object_at("painting",Vector2(272,281),.93)
	if carrying:
		attach_picture()
	tasks()

func attach_picture():
	picture = object_at("painting",Vector2.ZERO,1)
	picture.reparent(game.hero,false)
	picture.position = Vector2(0,-1)
	picture.scale = Vector2.ONE*.17

func yard():
	reset_room("car",Rect2(72,344,820,81))
	student(player_role(),Vector2(110,382),1,3.2)
	student(12,Vector2(615,363),-1,3.65)
	obstacles.append(Rect2(580,330,70,61))
	attach_picture()
	tasks()

func tasks():
	points.clear()
	var goal = ""
	match location:
		"move":
			if game._index<0:
				points["收拾书包"] = Vector2(590,339)
				goal = "清晨  ·  去窗边的纸箱收拾书包"
			elif game._index==2 and !carrying:
				points["回客厅"] = Vector2(852,383)
				points["展开送别画"] = Vector2(285,340)
				goal = "床边还放着朋友们送的画"
			else:
				points["去客厅"] = Vector2(852,383)
				goal = "带画下楼" if carrying else "去客厅看看家人"
		"landing":
			points["回卧室"] = Vector2(102,348)
			match game._index:
				0:
					points["找姐姐"] = Vector2(332,336)
					goal = "姐姐站在窗边"
				1:
					points["找弟弟"] = Vector2(649,370)
					goal = "弟弟在楼梯边朝你招手"
					people[11].pose = "wave"
				2:
					if carrying:
						points["去车旁"] = Vector2(853,332)
						goal = "从右侧楼梯下楼"
					else:
						goal = "回卧室取画"
				5:
					points.clear()
					points["整理衣服"] = Vector2(727,453)
					goal = "最后一箱  ·  把衣服叠好"
				6:
					points.clear()
					points["出发"] = Vector2(853,332)
					goal = "从右侧楼梯下楼"
		"car":
			if game._index==5 and !photographed:
				points["拍下送别画"] = Vector2(447,401)
				goal = "给画拍张照，留在纪念册里"
			elif game._index==5:
				points["回屋收拾"] = Vector2(128,374)
				goal = "回屋收拾最后一箱"
			else:
				points["试着放画"] = Vector2(463,367)
				goal = "走到打开的后备箱前"
	explore(goal)

func interact():
	if busy or game.phase!="explore" or game._confirm or near=="" or Time.get_ticks_msec()<game.unlock:
		return
	busy = true
	prompt.hide()
	status.hide()
	game.phase = "playing"
	game.hero.pose = ""
	match near:
		"收拾书包":
			game.hero.facing = 2
			packing.active = true
			game.play_sound(2)
			await game.pause(.55)
			game.hero.backpack = true
			game.hero.queue_redraw()
			await line(-2,"搬去另一个城市，我就得换学校，重新交朋友了。")
			question(0)
		"去客厅","回客厅": living(false)
		"回卧室":
			bedroom()
			if carrying:
				picture.queue_free()
				attach_picture()
			tasks()
		"找姐姐":
			game.hero.facing = 1
			people[10].serious = true
			await line(10,"我不想搬！我的朋友都在这儿。")
			await line(10,"换了中学，我肯定适应不了，也交不到新朋友。我想留下来。")
			question(1)
		"找弟弟":
			game.hero.facing = 1
			people[11].pose = ""
			var hop = create_tween().set_loops(2)
			hop.tween_property(people[11],"position:y",360,.15)
			hop.tween_property(people[11],"position:y",371,.16)
			await hop.finished
			await line(11,"太好了！我早就想离开现在的学校，去新学校上学了！")
			question(2)
		"展开送别画":
			game.hero.facing = 2
			picture.z_index = 5
			var reveal = create_tween().set_parallel()
			reveal.tween_property(picture,"position",Vector2(480,373),.6)
			reveal.tween_property(picture,"scale",Vector2.ONE*2.85,.6)
			await reveal.finished
			await line(-2,"收到这幅画的时候，我高兴极了。大家把我们都画进去了！")
			await line(-2,"我要把它挂在床边。每天一睁眼，就能想起他们喜欢我、支持我。")
			picture.queue_free()
			carrying = true
			game.hero.facing = 1
			attach_picture()
			tasks()
		"去车旁": yard()
		"试着放画":
			game.hero.facing = 2
			picture.reparent(world)
			picture.z_index = 3
			var lift = create_tween().set_parallel()
			lift.tween_property(picture,"position",Vector2(480,289),.6)
			lift.tween_property(picture,"scale",Vector2.ONE*1.22,.6)
			await lift.finished
			await game.pause(.8)
			await picture.create_tween().tween_property(picture,"position",Vector2(325,333),.55).finished
			picture.z_index = 0
			obstacles.append(Rect2(224,320,201,33))
			game.hero.facing = 1
			await line(12,"后备箱都塞满了。画这么大，放不进去，只好留下了。")
			question(3)
		"拍下送别画":
			game.hero.facing = -1
			await move_to(Vector2(447,401),.24)
			game.hero.pose = "phone"
			await game.pause(.45)
			shade.color = Color("fffcecbb")
			shade.show()
			await create_tween().tween_property(shade,"color:a",0.0,.34).finished
			shade.hide()
			shade.color = Color("344161",0)
			photographed = true
			tasks()
		"回屋收拾": living(true)
		"整理衣服":
			game.hero.facing = 0
			packing.active = true
			game.play_sound(2)
			var fold = create_tween().set_parallel()
			fold.tween_property(clothes,"position",Vector2(802,483),.54)
			fold.tween_property(clothes,"scale",Vector2(.62,.3),.54)
			await fold.finished
			await clothes.create_tween().tween_property(clothes,"position:y",535,.32).finished
			clothes.hide()
			await line(12,"你正好需要几件衣服。等你过生日，我们就送你衣服吧。")
			await line(-2,"可是我想要的是别的东西……")
			question(6)
		"出发":
			game.hero.facing = -1
			await game.pause(.65)
			game.play_sound(2)
			shade.show()
			await create_tween().tween_property(shade,"color:a",1.0,1.1).finished
			game._stamp += 1
			game._finish_story()

func question(index:int):
	game._index = index
	game._show_item()
	game._speaker.text = ["心里想","回应姐姐","弟弟的想法","我的感受","回应家人","心里想","生日礼物"][index]

func respond(choice:int):
	game.phase = "playing"
	game.panel.hide()
	game._toggle.hide()
	game._next.hide()
	game._progress.hide()
	var words = game._items[game._index].options[choice]
	match game._index:
		0,2,3,5:
			await line(-2,words)
			if game._index==3:
				question(4)
				return
		1:
			if choice==2:
				await move_to(Vector2(377,333),.45)
				people[10].pose = "talk"
			await line(0,["姐，我们得搬过去。","新房间你想怎么布置呀？","抱抱，事情没看起来那么严重。","你说得对，这太不公平了。","我们可以常回来看看朋友呀。"][choice])
			await reply_to(10,choice)
			if choice==2:
				await move_to(Vector2(331,337),.4)
		4:
			if choice<4:
				await line(0,words.trim_prefix("“").trim_suffix("”") if choice<3 else "这太不公平了！")
			else:
				game.hero.facing = -1
				await game.pause(1.6)
			await reply_to(12,choice)
			await line(12,"这次画先留在家里，下次回来我们再取。")
			carrying = false
			question(5)
			return
		6:
			game.hero.facing = -1
			if choice<3:
				await line(0,["我不想要衣服，能直接给我钱吗？","这不公平！","这不是我想要的礼物。"][choice])
				await line(12,["你想自己挑礼物呀？","怎么啦？","那你想收到什么呀？"][choice])
			elif choice==3:
				game.hero.facing = 1
				await move_to(Vector2(851,404),.68)
			else:
				game.hero.serious = true
				game.hero.queue_redraw()
				await line(12,"怎么不高兴了？")
			packing.active = false
	tasks()

func album(card):
	UI.keepsake(card,2)
