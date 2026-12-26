class_name AssessmentScoring
extends RefCounted

const UNDERSTANDING := {"Ex3": 0.3, "Ex4": 0.3, "T2": 0.4, "T4": 0.4, "Ci3": 0.3, "Ci4": 0.4, "F1": 0.4, "F5": 0.4, "F6": 0.4, "Co4": 0.3, "Co5": 0.4}
const REGULATION := {"Ex2": 0.3, "Ex5": 0.4, "Ex6": 0.3, "T3": 0.3, "T5": 0.5, "T6": 0.5, "Ci2": 0.4, "Ci3": 0.3, "Ci5": 0.4, "Ci6": 0.4, "F1": 0.5, "F3": 0.4, "F4": 0.4, "F6": 0.5, "Co2": 0.3, "Co3": 0.3, "Co6": 0.5}


static func calculate(answers: Array[Dictionary]) -> Dictionary:
	var scores := {}
	for answer in answers:
		var item_id := str(answer.get("item_id", ""))
		if item_id.is_empty() or scores.has(item_id):
			return {}
		scores[item_id] = float(answer.get("item_score", 0))
	if scores.size() != 33:
		return {}
	var d := absf(scores["T1"] - scores["F7"]) + absf(scores["Ci1"] - scores["Co7"]) + absf(scores["Co3"] - scores["Ci7"])
	return {
		"consistency_d": d,
		"consistency_acceptable": d <= 5.0,
		"understanding": _weighted(scores, UNDERSTANDING),
		"regulation_assertiveness": _weighted(scores, REGULATION),
	}


static func _weighted(scores: Dictionary, weights: Dictionary) -> float:
	var result := 0.0
	for item_id in weights:
		result += float(scores[item_id]) * float(weights[item_id])
	return result
