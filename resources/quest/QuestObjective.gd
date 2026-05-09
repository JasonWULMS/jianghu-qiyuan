extends Resource
class_name QuestObjective

## 任务目标

enum ObjectiveType {
	KILL,       ## 击杀
	COLLECT,    ## 收集
	TALK,       ## 对话
	REACH,      ## 到达
	LEARN,      ## 学习
	DEFEAT,     ## 击败
	ESCORT,     ## 护送
}

@export var objective_type: ObjectiveType = ObjectiveType.KILL
@export var target_id: String = ""
@export var target_name: String = ""
@export var required_amount: int = 1
@export var description: String = ""

var current_amount: int = 0

func is_complete() -> bool:
	return current_amount >= required_amount

func get_progress_text() -> String:
	return "%d/%d" % [current_amount, required_amount]

func to_dict() -> Dictionary:
	return {
		"objective_type": objective_type,
		"target_id": target_id,
		"required_amount": required_amount,
		"current_amount": current_amount,
	}

func from_dict(data: Dictionary) -> void:
	objective_type = data.get("objective_type", ObjectiveType.KILL)
	target_id = data.get("target_id", "")
	required_amount = data.get("required_amount", 1)
	current_amount = data.get("current_amount", 0)
