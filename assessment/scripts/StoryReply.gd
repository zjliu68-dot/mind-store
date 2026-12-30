extends RefCounted

# Only externally observable speech/actions. Never pass the item, answer record or scores.
# Each row contains speaker, public scene, and five pairs (observed event, offline line).
const BEATS := {
	"Ex2":["小雨","你提议去海边，刚刚否定了露营的建议。",
		["对方没有说话","我刚才说话声音有点大。"],
		["对方问你为什么不喜欢露营","我是怕晚上睡帐篷会冷。"],
		["对方听完理由，解释了露营的提议","哦，你是这么想的。我还是想去海边。"],
		["对方也用轻蔑的语气回应","干嘛用这种口气跟我说话呀？"],
		["对方说自己也不喜欢去海边","哦，原来你也不喜欢去海边啊。"]],
	"Ex6":["浩浩","你想跟所有朋友一起玩。刚才大家争论去海边还是露营，最后分成了两组。现在你和同伴边走边聊。",
		["对方说别担心，事情会解决","嗯……我就是还想跟大家一块儿去。"],
		["对方说：你看看我们交的都是些什么朋友！","我也挺气的，可他们还是咱们的朋友啊。"],
		["对方说硬逼别人去只会更糟","也是，谁都不想被人硬拉着去。"],
		["对方说了个玩笑","噗，你怎么这时候还逗我啊。"],
		["对方说朋友们连去哪儿都商量不好，真失望","是啊，明明大家都想出去玩。"]],
	"T6":["萌萌","你在班级漫画里给同学画了大象耳朵，大家刚刚笑了。你是同班同学，只接对方的话，不评价对错。",
		["对方抗议耳朵不是这样的","嗯，我把耳朵画得太大了。"],
		["对方走过来说这样画让自己不舒服","我以为你也会觉得好玩……对不起。"],
		["对方说不舒服，问能不能擦掉大耳朵","好，橡皮在我笔袋里。"],
		["",""],
		["对方骂了你，撕掉了画","哎！画都撕破了……"]],
	"T3":["佩佩","萌萌把你的鼻子画得特别大，你正拿着漫画。",
		["对方说他们过会儿会笑别人","可画上这个大鼻子还是我啊。"],
		["对方说萌萌太过分了","我就是不想让大家传着看。"],
		["对方说只是一幅画","可大家一看就知道画的是我。"],
		["对方说了个笑话","我现在有点笑不出来。"],
		["对方说是你开不起玩笑","可我没说过想被画成这样。"]],
	"Ci2":["姐姐","你要搬家了，舍不得这里的朋友，担心新学校。",
		["对方说搬家是必要的","我知道，可我还是舍不得她们。"],
		["对方聊起布置新房间","我还想把大家的合照贴在床头。"],
		["对方抱了你，说事情没那么严重","让我再抱一会儿吧。"],
		["对方说这很不公平","我连跟她们好好告别的时间都不多了。"],
		["对方说可以常回来看看朋友","那我想先跟她们约个日子。"]],
	"Ci5":["家人","搬家时后备箱已经满了，画放不下，不能承诺带走。",
		["对方说带走这幅画非常重要","我听见了。你一直把这幅画收得好好的。"],
		["对方提出少带衣服换空间","衣服可以折，可画框比箱子还宽。"],
		["对方说画留下自己也留下","先别走开，我们还在这儿呢。"],
		["对方抱怨不公平","你盼着带上它，我知道。"],
		["对方没有说话","我先把画靠在墙边，免得碰坏。"]],
	"F1":["小满","放学后你提议艺术节扮小鸡，大家还没决定。",
		["对方问能不能换个装扮","你还有别的点子吗？"],
		["对方说主意很糟糕","啊，我还以为大家会喜欢呢。"],
		["对方没有说话","我先把这个点子记下来。"],
		["对方说不喜欢","哦，原来你不喜欢这个。"],
		["对方抗议装扮很怪","我还觉得小鸡走路挺有意思的。"]],
	"F6":["小杰","艺术节上你的小鸡服装一直掉，走路不方便。",
		["对方说没关系","嗯，我先停一下。"],
		["对方帮你修好服装","谢谢，这下尾巴不往下滑了。"],
		["对方没有动作","等等，我得先扶住尾巴。"],
		["对方笑了","哎呀，我都快走不动了。"],
		["对方也拆开了自己的装扮","哈哈，你那件也散架啦！"]],
	"Co3":["妈妈","晚饭时你告诉孩子要送一条裤子和一件外套作为生日礼物。只接孩子刚才的言行，不推测愿望，不承诺换礼物。",
		["对方说这不是想要的礼物","原来你想要的不是衣服。"],
		["对方说这不公平","我们想着你最近又长高了。"],
		["对方起身离开","饭还没吃完呢。"],
		["对方摆出不高兴的表情","怎么啦？刚才还在聊生日呢。"],
		["对方说宁愿直接拿钱","你想自己挑礼物呀。"]]
}
var history: Array[String] = []
var group := ""

func _remember(text: String) -> void:
	history.append(text)
	if history.size() > 2:
		history.pop_front()

func observe(id: String, choice: int) -> Dictionary:
	var scope := id.left(id.length()-1)
	if group != scope:
		history.clear()
		group = scope
	if id == "Ex5":
		# Only observable actions, never their reasons.
		var action: String = ["走开了","看了看手机","加入了争论","回来后试着劝和","深呼吸了一下"][choice]
		_remember("大家争论越来越激烈，对方"+action+"。")
	if (id=="T6" and choice==3) or not BEATS.has(id):
		return {}
	var beat: Array = BEATS[id]
	var pair: Array = beat[2+choice]
	# Only the excursion and festival groups share a conversation.
	var context := ""
	if id in ["Ex6","F6"]:
		context = "此前在场见闻：" + "；".join(history)
	var result := {"speaker":beat[0],"fallback":pair[1],
		"prompt":"角色：%s。%s\n%s\n刚才：%s。" % [beat[0],beat[1],context,pair[0]]}
	if id in ["Ex2","F1"]:
		var state: String = ["没有接话","询问理由","交换了意见","双方语气紧张","表达了不同偏好"][choice] if id == "Ex2" else ["提出换装","否定提议","没有接话","不赞同","提出异议"][choice]
		_remember(("讨论露营：" if id == "Ex2" else "讨论小鸡装扮：")+str(pair[0])+"（"+state+"）")
	return result

func generate(event: Dictionary) -> String:
	var system := "你在给校园游戏写一句能直接配音的中文台词。用指定角色平时说话的口吻接住对方刚说的话，简短、自然，符合当时的关系和心情。只输出一对中文双引号包住的台词，引号外不能有任何内容。禁止动作、神态、心理旁白、说话人标签、舞台提示、说教或新增事实。最多两句，共40字以内。"
	var result := await AIManager.generate_text(event.prompt,system,96)
	if not result.get("success",false):
		return event.fallback
	return spoken_line(str(result.get("text","")),event.fallback)

func spoken_line(raw:String, fallback:String) -> String:
	var line := raw.strip_edges()
	if not line.begins_with("“") or not line.ends_with("”"):
		return fallback
	line = line.substr(1,line.length()-2).strip_edges()
	if line.is_empty() or line.length()>40 or line in [AIManager.SAFE_REPLY,AIManager.DISTRESS_REPLY]:
		return fallback
	for word in ["分数","选项","正确","错误","测评","得分","你应该","作为AI","：",":","\n","<","*","“","”","\"","（","(","【","撇嘴","撇了","踢着","低下头","叹了","看着你","地说","说道"]:
		if line.contains(word):
			return fallback
	return line

