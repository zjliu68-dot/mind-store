extends Node

func _ready() -> void:
	var town = preload("res://assessment/scenes/Town.tscn").instantiate()
	add_child(town)
	for avatar in [town.UI.GIRL,town.UI.BOY]:
		town._start(avatar)
		assert(GameManager.assessment_avatar == avatar)
		for i in town.FEET.size():
			town._go(i)
			assert(not town.path.is_empty())
			for j in 240:
				town._process(0.045)
				if town.modal:
					break
			assert(town.near == i and town.modal != null)
			town._close()
	_check_memory()
	print("Town and NPC checks passed")
	get_tree().quit()

func _check_memory() -> void:
	var memory := preload("res://assessment/scripts/StoryReply.gd").new()
	assert(memory.observe("Ex1",0).is_empty())
	var silent := memory.observe("Ex2",0)
	assert("没有说话" in silent.prompt and "难受" not in silent.prompt)
	assert(memory.observe("Ex4",3).is_empty())
	assert(memory.observe("Ex5",3).is_empty())
	var reply := memory.observe("Ex6",0)
	assert("没有说话" in reply.prompt and "劝和" in reply.prompt)
	assert("得分" not in reply.prompt and "score" not in reply.prompt)
	var next := memory.observe("Ci2",0)
	assert(memory.history.is_empty() and "露营" not in next.prompt)
	for id in ["Ci1","Co5","Co7"]:
		assert(memory.observe(id,1).is_empty())
	for id in memory.BEATS:
		for i in 5:
			var event := memory.observe(id,i)
			if (id=="T6" and i==3) or (id=="T1" and i in [0,3]) or (id=="Co6" and i==3):
				assert(event.is_empty())
				continue
			assert(event.fallback.length() <= 40 and not event.fallback.is_empty())
