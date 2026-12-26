extends SceneTree

func _initialize() -> void:
	root.get_node("GameManager").set("selected_assessment_story", "excursion")
	var scene: Control = load("res://assessment/scenes/AssessmentFull.tscn").instantiate()
	root.add_child.call_deferred(scene)
	_verify.call_deferred(scene)


func _verify(scene: Node) -> void:
	if scene._story_stage == null:
		push_error("假期出游场景未创建")
		quit(1)
		return
	for item_index in range(6):
		scene._story_stage.show_beat(item_index)
		await process_frame
		if item_index in [0, 1, 2, 3, 4]:
			var table_area := Rect2(390, 130, 180, 90)
			for actor in scene._story_stage._actors.values():
				if actor.visible and table_area.intersects(Rect2(actor.position, actor.size)):
					push_error("人物遮挡桌面")
					quit(1)
					return
	quit()

