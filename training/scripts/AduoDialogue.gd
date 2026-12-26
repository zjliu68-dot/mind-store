class_name AduoDialogue
extends RefCounted

## Aduo has three hand-written layers. Which one is heard depends only on
## progress: the first visit, the gap between the two stories, and closing time.

const PATH := "res://training/data/aduo_dialogue.json"
const LAYER_INTRO := "intro"
const LAYER_GUIDE := "guide"
const LAYER_CLOSING := "closing"


static func load_data() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return parsed if parsed is Dictionary else {}


static func select_layer(completed: Dictionary, unlocked: Dictionary) -> String:
	var xulele_done := bool(completed.get("许乐乐", false))
	var fangyao_done := bool(completed.get("方瑶", false))
	var fangyao_unlocked := bool(unlocked.get("方瑶", false))
	if xulele_done and fangyao_done:
		return LAYER_CLOSING
	if xulele_done and fangyao_unlocked:
		return LAYER_GUIDE
	return LAYER_INTRO


static func get_layer(layer_id: String) -> Dictionary:
	var data := load_data()
	var layer: Variant = data.get(layer_id, {})
	if not layer is Dictionary:
		return {}
	# Both the wrapped {start, nodes} layout and a bare dialogue dictionary work.
	if layer.has("nodes"):
		return layer
	if data.has("nodes"):
		return data
	return {}
