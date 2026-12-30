extends Node

const Prop = preload("res://assessment/scripts/StoryProp.gd")
const Cast = preload("res://assessment/scripts/SummerCast.gd")
const UI = preload("res://assessment/scripts/StoryUI.gd")
# Location, cast, interactive prop, verb, dialogue. Empty verbs continue the same exchange.
const SCENES = {

	"Ci1":["move",[10,11,12],"box","打开纸箱",[[12,"我们要搬到另一个城市了。"],[-1,"你要去新的学校，也要重新结交朋友。"]]],
	"Ci2":["move",[10,11,12],"box","听姐姐说",[[10,"我不想搬！我的朋友全在这儿。"],[10,"我适应不了新学校，也交不到新朋友。我想留下来。"]]],
	"Ci3":["move",[11,10,12],"box","听听弟弟的话",[[11,"太好了！我早就想离开现在的学校，去新学校了！"]]],
	"Ci4":["move",[12,10,11],"painting","展开送别画",[[-1,"朋友们合画了这幅送别画。你高兴得想把它挂在床边。"],[-1,"每天一睁眼，你就能想起他们一直喜欢你、支持你。"],[12,"车里已经塞满了，这幅画只能留下。"]]],
	"Ci5":["car",[12,10,11],"painting","",[]],
	"Ci6":["car",[12,10,11],"painting","",[[12,"我知道你一直坚持要带上它。可这次真装不下了。"],[12,"下次回来，我们再把画取走。"]]],
	"Ci7":["move",[12,10,11],"coat","整理最后一箱",[[12,"你过生日时，我们想送你几件衣服，正好用得上。"],[-1,"你心里想要的却是别的东西。"]]],
	"F1":["room",[13,14,5],"chick","看看装扮草图",[[13,"艺术节要分组展示，要不我们扮成一群小鸡？"],[-1,"你一点也不喜欢这个主意。"]]],
	"F2":["room",[13,14,5],"idea","亮出自己的草图",[[0,"我有个主意！我们扮成我最喜欢的动画里的角色吧！"],[-1,"你兴奋地说完，没人接话。"]]],
	"F3":["room",[13,14,5],"chick","查看定稿",[[13,"那就定下来了，大家扮小鸡。"],[-1,"你还是很不喜欢这个方案。"]]],
	"F4":["show",[13,14,5],"badge","登台展示",[[-1,"艺术节当天，大家排好队，跟着节拍走上舞台。"],[-1,"台下响起热烈的掌声。小鸡装扮大获成功！"]]],
	"F5":["show",[14,13,5],"fall","看看小杰",[[-1,"小杰的鸡冠和尾巴掉了下来，衣服散开了。"],[-1,"他几乎迈不开步子。"]]],
	"F6":["show",[14,13,5],"fall","",[[14,"怎么又掉了！我一走，它们就往下滑。"]]],
	"F7":["show",[13,14,5],"form","接过报名表",[[13,"开放日还有文艺演出，你会报名吗？"]]],
	"Co1":["home",[11,12],"wish","说出生日愿望",[[0,"下周就是我的生日了，我特别想收到这份礼物！"],[11,"你这么不讨人喜欢，净给家里丢脸，什么礼物都不配拿！"]]],
	"Co2":["home",[11,12],"wish","",[]],
	"Co3":["home",[12,11],"coat","看看家人挑的衣服",[[12,"你慢慢长大了，正需要一条裤子和一件外套。"],[12,"我们打算把这两件衣服送给你当生日礼物。"]]],
	"Co4":["room",[4,5,15],"chat","走到朋友身边",[[4,"今天怎么这么生气？"],[-1,"第二天上课前，你气呼呼地讲了昨晚的事。"],[4,"你真是个傻瓜，脸皮也太厚了吧！"],[4,"我想要什么就自己存钱买，哪能什么都指望别人送？"]]],
	"Co5":["room",[4,5,15],"chat","",[[5,"那你过生日时，家里人不送你喜欢的东西，他们就是小气鬼！"],[-1,"小雨没有回答。"]]],
	"Co6":["room",[4,5,15],"chat","",[[15,"浩浩，你真讨厌！"],[-1,"思思又说了浩浩家人的坏话。教室里的气氛越来越紧张。"]]],
	"Co7":["fork",[],"gate","走出校门",[[-1,"离开时，你想起自己快要搬到另一个城市了。"],[-1,"到了那里，你要去新学校，结交新朋友。"]]]
}
const RESPONSES = {

	"Ci7":["我更想自己拿钱去挑。","这不公平！","我想要的礼物不是衣服。","",""],
	"F7":["我报名！","需要帮忙的话，我可以来。","我怕演不好，就不报了。","听起来挺有趣，我报名！","参加演出我会很不好意思。"],
	"Co2":["你凭什么这么说我？","","","我想说说这件事。","咱们聊点别的吧。"],
	"Co6":["先别吵了，大家都缓一缓。","每家情况不一样，你们说的都有点道理。","我也有话要说！","","对了，下一节是什么课？"]
}
var game
var prop
var people := {}
var location := ""
var current := ""
var active_scene: Array
var reward := ["","漫画页","送别画纪念卡","小鸡徽章","愿望卡"]
var entry := true
var joining := true
var repaired := false
var removed := false
signal resumed

func checkpoint(caption:String):
	game.cue("resume",caption+"  E")
	await resumed
	game.phase = "playing"
	game.action.hide()

func setup(owner_game):
	game = owner_game
	game._started_at = Time.get_datetime_string_from_system(true)
	prepare()

func prepare():
	if game._index+1==game._items.size():
		game.cue("collect","收好"+reward[game._story_index])
		return
	current = game._items[game._index+1].id
	active_scene = SCENES[current]
	entry = location!=active_scene[0]
	location = active_scene[0]
	people.clear()
	for node in game._story_stage.get_children():
		game._story_stage.remove_child(node)
		node.queue_free()
	game._background.texture = load("res://assessment/art/"+location+".png")
	var role = int(GameManager.assessment_avatar==UI.GIRL)
	game.hero = student(role,Vector2(110 if entry else 321,389),1)
	if location=="room" and entry:
		game.hero.position = Vector2(128,386)
	if location=="home":
		game.hero.position = Vector2(177,408)
	people[0] = game.hero
	var spots = [Vector2(641,389),Vector2(566,277),Vector2(766,337),Vector2(393,277)]
	for i in active_scene[1].size():
		var key = active_scene[1][i]
		var person = student(key,spots[i],0 if i in [1,3] else -1)
		if key in [6,12]:
			person.scale *= 1.08
		elif key==11:
			person.scale *= .88
		people[key] = person
	if location=="room":
		if !entry:
			game.hero.position = Vector2(342,363)
			game.hero.seated = true
		# Hold seats through the exchange, even when the speaker changes.
		var seats = {6:Vector2(285,285),7:Vector2(618,363),8:Vector2(746,315),9:Vector2(203,358),
			13:Vector2(618,363),14:Vector2(728,278),5:Vector2(227,338),4:Vector2(618,363),15:Vector2(759,340)}
		for key in active_scene[1]:
			var person = people[key]
			person.position = seats[key]
			person.seated = key in [4,7,13]
			person.facing = 0 if key==6 else (1 if person.position.x<480 else -1)
	if location in ["car","move"]:
		people[12].position = Vector2(660,390)
		people[12].facing = -1
		people[10].position = Vector2(589,319) if location=="move" else Vector2(199,362)
		people[10].facing = -1 if location=="move" else 1
		people[11].position = Vector2(826,393)
		people[11].facing = -1
	if location=="home":
		if !entry:
			game.hero.position = Vector2(295,464)
			game.hero.seated = true
		people[11].position = Vector2(666,464)
		people[11].facing = -1
		people[11].seated = true
		people[12].position = Vector2(472,338)
		people[12].facing = 0
	prop = Prop.new()
	prop.kind = active_scene[2]
	prop.position = Vector2(480,388)
	if location=="room":
		prop.position = Vector2(480,347)
	if location=="home":
		prop.position = Vector2(480,431)
		prop.scale = Vector2.ONE*.8
	if location=="car":
		prop.position = Vector2(474,414)
		prop.scale = Vector2.ONE*.88
	game._story_stage.add_child(prop)
	if location=="show":
		people[14].position = Vector2(641,382)
		people[14].facing = -1
		people[13].position = Vector2(432,272)
		people[13].facing = 0
		people[5].position = Vector2(766,368)
		for kid in people.values():
			kid.costume = true
			kid.get_child(0).position.y -= 4
		game.hero.costume = joining
		game.hero.broken = removed
		people[14].broken = current=="F7" and !repaired
		if current in ["F5","F6"]:
			prop.position = Vector2(641,393)
			if current=="F6":
				prop.progress = 1
				people[14].broken = true
	if active_scene[3]=="":
		play()
	else:
		var verb = "到台边观看" if current=="F4" and !joining else active_scene[3]
		game.cue("object",verb+"  E")
		game.action.size.x = 244
		game.action.position.x = 358

func student(role,feet,face):
	var kid = game.actor(game._story_stage,role,feet,3.45)
	kid.facing = face
	kid.backpack = location in ["car","fork"]
	return kid

func walk(kid,point:Vector2,duration:float) -> Tween:
	kid.facing = 1 if kid.position.x<point.x else -1
	kid.pose = "walk"
	var motion = kid.create_tween()
	motion.tween_property(kid,"position",point,duration)
	motion.tween_callback(kid.set.bind("pose",""))
	return motion

func play():
	game.phase = "playing"
	game.action.hide()
	if entry:
		if location=="room":
			await walk(game.hero,Vector2(342,363),.86).finished
			game.hero.seated = true
			game.hero.queue_redraw()
		elif location=="home":
			game.hero.position = Vector2(175,412)
			await walk(game.hero,Vector2(295,464),.86).finished
			game.hero.seated = true
			game.hero.queue_redraw()
		else:
			await walk(game.hero,Vector2(321,389),.86).finished

	if current=="F5":
		people[14].pose = "walk"
		await create_tween().tween_property(people[14],"position:x",624,.3).finished
		people[14].pose = ""
		people[14].broken = true
		people[14].queue_redraw()
	prop.active = true
	if current in ["Ci4","F1","F2","F3","Co3"]:
		prop.scale = Vector2.ONE*.62
		create_tween().tween_property(prop,"scale",Vector2.ONE*1.12,.42)
	if current=="F4":
		prop.hide()
		await checkpoint("跟着节拍亮相" if joining else "观看小组展示")
		game.play_sound(3)
		for kid in people.values():
			if kid==game.hero and !joining:
				continue
			var dance = create_tween().set_loops(3)
			dance.tween_property(kid,"position:y",kid.position.y-14,.18)
			dance.tween_property(kid,"position:y",kid.position.y,.18)
	if current in ["Ci1","Co1"]:
		game.play_sound(game._story_index)
	for line in active_scene[4]:
		if current=="F4" and "掌声" in line[1] and GameManager.audio_enabled:
			game.sounds.stream = load("res://assessment/audio/applause.wav")
			game.sounds.volume_db = -10
			game.sounds.play()
		if current=="Ci4" and line[0]==12:
			game.clear_layer()
			await checkpoint("把画带到车旁")
			await create_tween().tween_property(prop,"position",Vector2(474,297),.65).finished
			location = "car"
			game.play_sound(2)
			game._background.texture = load("res://assessment/art/car.png")
			prop.position = Vector2(474,414)
			prop.scale = Vector2.ONE*.88
			people[10].position = Vector2(199,362)
			people[10].facing = 1
			await game.pause(.65)
		if current=="Co1" and line[0]==11:
			game.clear_layer()
			await checkpoint("听弟弟说")
		var speaker = people.get(line[0])
		if speaker and current!="F5":
			speaker.pose = "talk"
		game.say(Cast.NAMES[line[0]] if line[0]>=0 else UI.TITLES[game._story_index],line[1])
		await game.pause(clampf(line[1].length()*.112+.48,1.55,4.1))
		if speaker:
			speaker.pose = ""
	game.clear_layer()
	game._index += 1
	game._show_item()

func respond(choice:int):
	game._next.text = "继续  ›"
	if current in game.memory.BEATS:
		game._speaker.text = {"Ci5":"妈妈","Co3":"妈妈","F1":"小满","F6":"小杰"}.get(current,game._speaker.text)
	else:
		game._speaker.text = "你的选择" if current in ["Ci7","Co2","Co6"] else "心里想"
		game._prompt.text = game._items[game._index].options[choice]
		if current in RESPONSES:
			var spoken = RESPONSES[current][choice]
			if spoken!="":
				game._speaker.text = "你"
				game._prompt.text = spoken
				game.hero.pose = "talk"
	if current=="F7":
		if choice in [0,1,3]:
			prop.kind = "signed"
		prop.progress = 0
	if current=="F3":
		joining = choice!=4
	if current=="F6" and choice==1:
		repaired = true
		walk(game.hero,Vector2(564,389),.45)
		prop.hide()
		people[14].broken = false
		people[14].queue_redraw()
	if current=="F6" and choice==4:
		removed = true
		game.hero.broken = true
		game.hero.queue_redraw()
	if (current=="Co6" and choice==3) or (current=="Co3" and choice==2) or (current=="Ci7" and choice==3):
		game.hero.seated = false
		walk(game.hero,Vector2(106,389),.72)
	if current=="Ci2" and choice==2:
		walk(game.hero,Vector2(536,319),.65)
	if current=="Co2" and choice==1:
		game.hero.pose = "breathe"
	if (current=="Co3" and choice==3) or (current=="Ci7" and choice==4):
		game.hero.serious = true
		game.hero.queue_redraw()

func album(page):
	var item = Prop.new()
	item.kind = ["","comic","painting","badge","wish"][game._story_index]
	item.active = true
	item.position = Vector2(269,228)
	item.scale = Vector2.ONE*1.4
	page.add_child(item)
	UI.label(page,Rect2(0,250,538,40),reward[game._story_index]+"已收入纪念册",17)
