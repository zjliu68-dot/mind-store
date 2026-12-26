class_name TrainingBank
extends RefCounted

const PATH := "res://training/data/training_scenarios.json"

static func load_scenarios() -> Array[Dictionary]:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var scenarios: Array[Dictionary] = []
	if parsed is Dictionary:
		for item in parsed.get("scenarios", []):
			if item is Dictionary and item.has("id") and item.has("dimension") and item.has("situation") and item.has("question"):
				scenarios.append(item)
	return scenarios

static func weakest_dimension(choices: Array[Dictionary]) -> String:
	var totals := {}
	var counts := {}
	for choice in choices:
		var dimension := str(choice.get("dimension", ""))
		if dimension.is_empty():
			continue
		totals[dimension] = int(totals.get(dimension, 0)) + int(choice.get("score", 0))
		counts[dimension] = int(counts.get(dimension, 0)) + 1
	var weakest := ""
	var lowest := 3.0
	for dimension in totals:
		var average := float(totals[dimension]) / float(counts[dimension])
		if average < lowest:
			lowest = average
			weakest = dimension
	return weakest

static func select_scenario(choices: Array[Dictionary], used_ids: Array[String] = []) -> Dictionary:
	var scenarios := load_scenarios()
	var weakest := weakest_dimension(choices)
	for scenario in scenarios:
		if scenario["dimension"] == weakest and not used_ids.has(str(scenario["id"])):
			return scenario
	for scenario in scenarios:
		if not used_ids.has(str(scenario["id"])):
			return scenario
	return {}
