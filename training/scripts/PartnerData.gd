extends RefCounted

# Stable IDs are also the seven positions around the player.
const NAMES := ["纪云月","孙浩","陈宇","吴子涵","妈妈","阿朵","团团"]
const ROLES := ["同班同学","同班同学","同班同学","漫画伙伴","家人","便利店店长","校园搭档"]
const PLACES := ["教学楼前","篮球场","池塘边","画展门口","红邮筒","便利店","校园广场"]
const ROUTES := [0,2,4,3,1,5,-1]
const BIOS := [
	"我们在同一个班，平时常和孙浩、陈宇一起玩。我们还一起做过小组作业。",
	"他和我一起上课、参加小测。我们也和纪云月、陈宇一起参加过小组活动。",
	"我们在同一个班，也在同一个班级群。我和他一起做过小组作业。",
	"我们一起画过校园漫画。她喜欢画画，为艺术节的作品准备了很久。",
	"我们住在一起。有些话很难当面说，我也可以试着写下来。",
	"她在操场东角的小店里工作。我有心事的时候，可以来这里和她聊聊。",
	"我的校园向导。点开校园故事地图，它会陪我找同学、看画展，还能一起收集星星。"
]
const CHAPTERS := [[0,1,2,5],[4,5],[1,2,5],[3],[2,5]]
# key -> character, sticker, title, text. No free text or assessment answers.
const NOTES := {
	"gift":[6,"letter","第一份礼物","团团送我一本伙伴册。从今天起，我可以把我们的故事收在里面。"],
	"shop":[5,"candy","第一次进店","我推开小店的门，认识了店长阿朵。"],
	"pen":[0,"pen","一支备用铅笔","小测前，我把书包里的备用铅笔借给了纪云月。"],
	"returned":[0,"pen","考完以后","纪云月追出来，把借走的铅笔还给了我。"],
	"talk":[2,"water","考前聊几句","我和陈宇聊起了小测。他说自己也会紧张。"],
	"sugar":[5,"candy","今天会很好糖","小测前，阿朵送给我一颗透明糖纸包着的糖。"],
	"steps0":[1,"candy","台阶上的话","我跟孙浩说，我也有过紧张的时候。他抬起头来看我。"],
	"steps1":[1,"candy","回头看了一眼","我走向操场，回头看见孙浩还坐在台阶上。"],
	"steps2":[1,"candy","留一点空间","我轻轻给孙浩打气。他说还想再坐一会儿。"],
	"letter0":[4,"letter","写在纸上的气话","我把气话写在纸上，放在妈妈枕头下。"],
	"letter1":[4,"letter","空白的信纸","我在妈妈枕头下放了一张空白的纸。"],
	"letter2":[4,"letter","写给妈妈的话","我写下了自己的希望。下次看日记前，先问问我。"],
	"model0":[2,"water","桌上的碎片","陈宇读过我的纸条，收回了伸向模型的手。"],
	"model1":[2,"water","一张空白纸","我放下空白纸，和陈宇一起看着模型的碎片。"],
	"model2":[2,"water","一卷胶带","陈宇看完纸条，小声问我能不能去拿胶带。"],
	"art0":[3,"pen","走出几步","我走出几步，听见吴子涵在身后轻轻叫我。"],
	"art1":[3,"pen","并排坐一会儿","我坐在吴子涵旁边，等她慢慢开口。"],
	"art2":[3,"pen","等一等","我又问了一次。吴子涵说还想等一等。"],
	"chat0":[2,"mint","一条私信","我给陈宇发消息，请他把照片删掉。"],
	"chat1":[2,"mint","把担心说出来","我告诉陈宇，照片里的同学看到可能会难过，请他删掉照片。"],
	"chat2":[2,"mint","我发出的消息","我回复陈宇，说他想发就发。"],
	"star":[6,"candy","一起收集星星","我和团团在校园里找到了第一颗星星。"],
	"day":[0,"candy","小测前的几分钟","我在小店遇到了正在找笔的纪云月。"],
	"home":[4,"letter","妈妈的回信","我在书包里找到了妈妈写的回信。她问我周末能不能聊聊。"],
	"broken":[2,"water","摔坏的模型","模型摔坏了。我听到了陈宇对那天的解释。"],
	"picture":[3,"pen","画展角落里的她","我和吴子涵在展厅里聊起了她的画。"],
	"photo":[2,"mint","群里的照片","班级群里出现了一张照片，我和陈宇聊起这件事。"]
}
const BASE := ["day","home","broken","picture","photo"]
const BRANCHES := {4:"steps",7:"letter",14:"model",17:"art",23:"chat"}
var people: Array[int] = [6]
var notes: Array[String] = []
var welcomed := false

func meet(i: int) -> bool:
	if i < 0 or i >= NAMES.size() or i in people:
		return false
	people.append(i)
	return true

func remember(key: String) -> bool:
	if not NOTES.has(key) or key in notes:
		return false
	meet(NOTES[key][0])
	notes.append(key)
	return true

func snapshot() -> Dictionary:
	return {"people":people,"notes":notes,"welcomed":welcomed}

func restore(raw: Variant, stamps: Array, titles: Array, echoes: Dictionary, stars: Array) -> void:
	if raw is Dictionary:
		welcomed = raw.get("welcomed") == true
		if raw.get("people") is Array:
			for i in raw.people:
				if i is int:
					meet(i)
		if raw.get("notes") is Array:
			for key in raw.notes:
				if key is String:
					remember(key)
	if welcomed:
		remember("gift")
	for c in BASE.size():
		if titles[c] in stamps:
			for i in CHAPTERS[c]:
				meet(i)
			remember(BASE[c])
	if titles[0] in stamps and str(echoes.get(0,"")).begins_with("“备用笔今天带好啦！”"):
		remember("pen")
		remember("returned")
	if not stars.is_empty():
		remember("star")
