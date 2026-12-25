extends RefCounted

# Each character has eight poses, followed by the same poses with eyes shut.
const SHEET = preload("res://assets/characters/school_cast.png")
const CAST := ["阿朵","纪云月","孙浩","陈宇","吴子涵","妈妈","同学"]
enum { CALM, HAPPY, WORRIED, SAD, SURPRISED, THINKING, RELIEVED, SERIOUS }
const MOODS := {"neutral":CALM, "happy":HAPPY, "surprised":SURPRISED, "sad":SAD}

static func frame(index: int, mood: int, time: float) -> int:
	var blink := fmod(time+index*0.73,3.87+index*0.12) < 0.13 and time > 0.2
	return index*16+mood+(8 if blink else 0)

static func region(index: int, mood: int, time: float, bust := false) -> Rect2:
	var column := frame(index,mood,time)%16
	return Rect2(column*48+4,index*56,40,40) if bust else Rect2(column*48,index*56,48,56)

static func draw(canvas: CanvasItem, who: String, foot: Vector2, height: float, mood: int, time: float, flip := false) -> void:
	var index := CAST.find(who)
	if index < 0:
		return
	var center := foot.round()
	var width := roundf(height*48.0/56.0)
	var bob := roundf(sin(time*2.5+index)*height*0.009)
	if mood == HAPPY:
		bob -= roundf(maxf(0,sin(time*5))*height*0.02)
	if mood == SAD:
		bob += roundf(height*0.028)
	var start := center-Vector2(width*0.5,height-bob)
	canvas.draw_rect(Rect2(center-Vector2(width*0.26,height*0.043),Vector2(width*0.52,height*0.063)),Color("46203749"))
	canvas.draw_texture_rect_region(SHEET,Rect2(start.round(),Vector2(-width if flip else width,height-bob)),region(index,mood,time))

static func bust(who: String, mood: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = SHEET
	texture.region = region(CAST.find(who),mood,0,true)
	return texture

static func add_portrait(parent: Control, who: String, mood: int, pos: Vector2, extent := 110) -> void:
	var picture := TextureRect.new()
	picture.position = pos
	picture.size = Vector2.ONE*extent
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture = bust(who,mood)
	parent.add_child(picture)

static func story_mood(who: String, number: int, answer: int) -> int:
	match who:
		"纪云月": return WORRIED
		"孙浩":
			if number == 4:
				return [THINKING,SAD,THINKING][answer] if answer >= 0 else SAD
			return THINKING
		"妈妈": return THINKING
		"阿朵": return CALM if number in [6,22] else THINKING
		"陈宇":
			if number == 10:
				return SURPRISED if answer < 0 else WORRIED
			if number == 14 and answer >= 0:
				return [SAD,THINKING,RELIEVED][answer]
			if number == 13 and answer == 2:
				return THINKING
			return WORRIED
		"吴子涵":
			if number == 17 and answer == 1:
				return THINKING
			if number == 18 and answer == 1:
				return CALM
			if number == 19:
				return [HAPPY,THINKING,CALM][answer] if answer >= 0 else THINKING
			return SAD if number in [15,16,17] or answer == 2 else WORRIED
	return CALM
