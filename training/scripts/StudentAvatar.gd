extends RefCounted

# All training scenes share 48 x 56 frames (front, back, left, right).
const KEYS := ["look","hair","color","outfit","extra","bag"]
const TABS := ["形象","发型","发色","衣服","配饰","书包"]
const STYLES := {
	"look":["女生","男生"],
	"hair":["短发","小碎发","齐耳发","高马尾","双马尾","长直发"],
	"color":["墨黑","栗棕","蜜茶","红棕","深蓝"],
	"outfit":["海蓝校服","橙子卫衣","背带裤","运动服","店员制服"],
	"extra":["不佩戴","眼镜","蝴蝶结","棒球帽","糖果夹","小屋徽章","画家帽","薄荷围巾"],
	"bag":["不背包","天空蓝","向日葵","青草绿","爱心信封","团团背包"]
}
# 0..4 are chapter awards, 5 requires all stamps, 6 the three campus stars.
const REWARDS := {"extra":[-1,-1,-1,-1,0,2,3,4],"bag":[-1,-1,-1,-1,1,6],"outfit":[-1,-1,-1,-1,5]}
const GRADES := ["","一年级","二年级","三年级","四年级","五年级","六年级"]
const CLASSES := ["","星星班","小树班","海豚班","彩虹班","太阳班","月亮班"]
# Saved style indices are shared. Each look has its own cut and accessory artwork.
const BOY_HAIR := ["清爽短发","小碎发","蘑菇头","侧分发","小刺头","自然卷"]
const BOY_EXTRAS := ["不佩戴","眼镜","薄荷耳机","棒球帽","闪电夹","小屋徽章","画家帽","薄荷围巾"]
const START_HAIR := [4,1]

static func style_name(key: String, index: int, look: int) -> String:
	if look == 1:
		if key == "hair":
			return BOY_HAIR[index]
		if key == "extra":
			return BOY_EXTRAS[index]
	return STYLES[key][index]

const DEFAULT := {"grade":0,"group":0,"name":"","look":0,"hair":4,"color":1,"outfit":0,"extra":0,"bag":1}
static func reward(key: String, value: int) -> int:
	return REWARDS[key][value] if REWARDS.has(key) else -1

static func available(key: String, value: int, titles: Array, stamps: Array, stars: Array) -> bool:
	var id := reward(key,value)
	if id < 0:
		return true
	if id == 5:
		return stamps.size() == titles.size()
	if id == 6:
		return stars.size() == 3
	return titles[id] in stamps

static func valid_name(value: String) -> bool:
	if value.is_empty() or value.length() > 6:
		return false
	for i in value.length():
		var code := value.unicode_at(i)
		if not ((code>=0x3400 and code<=0x9fff) or (code>=65 and code<=90) or (code>=97 and code<=122) or (code>=48 and code<=57)):
			return false
	return true

static func restore(data: Variant, titles: Array, stamps: Array, stars: Array) -> Dictionary:
	if not data is Dictionary or not data.get("name") is String or not valid_name(data.name):
		return {}
	var result := DEFAULT.duplicate()
	result.name = data.name
	var grade = data.get("grade")
	var group = data.get("group")
	if grade is int and grade >= 0 and grade < GRADES.size():
		result.grade = grade
	if group is int and group >= 0 and group < CLASSES.size():
		result.group = group
	for key in KEYS:
		var n = data.get(key)
		if n is int and n >= 0 and n < STYLES[key].size() and available(key,n,titles,stamps,stars):
			result[key] = n
	return result

# Each row of the atlas contains a front, back and right-facing drawing.
# Left-facing frames are mirrored after stacking the selected layers.
const LAYERS = preload("res://assets/characters/student_layers.png")
const FRAME := Vector2i(48,56)
static var _parts: Image

static func region(row: int, step := 0) -> Rect2:
	return Rect2(step*48,row*56,48,56)

func sheet(data: Dictionary) -> Texture2D:
	if not _parts:
		_parts = LAYERS.get_image()
		if _parts.is_compressed():
			_parts.decompress()
	var image := Image.create(192,224,false,Image.FORMAT_RGBA8)
	var bank := int(data.look) * 3
	for direction in 3:
		var pose := Image.create(48,56,false,Image.FORMAT_RGBA8)
		var rows := [data.outfit,5+data.hair*5+data.color,35+data.look,45+data.bag,37+data.extra]
		for row in rows:
			pose.blend_rect(_parts,Rect2i((bank+direction)*48,row*56,48,56),Vector2i.ZERO)
		_walk_frames(image,pose,3 if direction==2 else direction)
		if direction==2:
			pose.flip_x()
			_walk_frames(image,pose,2)
	return ImageTexture.create_from_image(image)

func _walk_frames(sheet_image: Image,pose: Image,direction: int) -> void:
	for i in 4:
		var pos := Vector2i(i*48,direction*56)
		if i%2==0:
			sheet_image.blit_rect(pose,Rect2i(Vector2i.ZERO,FRAME),pos)
			continue
		var shift := 1 if i==1 else -1
		var spread := 3 if direction>=2 else 0
		sheet_image.blit_rect(pose,Rect2i(0,0,48,48),pos-Vector2i(0,1))
		for leg in 2:
			var x := leg*24
			var sign_x := -1 if leg==0 else 1
			var y := 46 if sign_x==shift else 47
			sheet_image.blit_rect(pose,Rect2i(x,48,24,8),pos+Vector2i(x+sign_x*spread,y))
